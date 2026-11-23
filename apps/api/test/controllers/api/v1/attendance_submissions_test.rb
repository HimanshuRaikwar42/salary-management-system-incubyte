require "test_helper"

class Api::V1::AttendanceSubmissionsTest < ActionDispatch::IntegrationTest
  setup do
    @organization = Organization.create!(name: "Attendance Org #{SecureRandom.hex(4)}", country_code: "IN", default_currency: "INR")
    @employee = Employee.create!(
      organization: @organization,
      employee_number: "EMP-ATT-01",
      first_name: "Maya",
      last_name: "Rao",
      email: "maya-#{SecureRandom.hex(4)}@example.com",
      country_code: "IN",
      employment_status: :active
    )
    @employee_user = User.create!(
      organization: @organization,
      employee: @employee,
      email: @employee.email,
      password: "Password123!",
      password_confirmation: "Password123!",
      role: :employee
    )
    SalaryProfile.create!(employee: @employee, pf_applicable: true, esic_applicable: false)
    @hr = User.create!(
      organization: @organization,
      email: "hr-#{SecureRandom.hex(4)}@example.com",
      password: "Password123!",
      password_confirmation: "Password123!",
      role: :hr
    )
    SalaryStructure.create!(
      employee: @employee,
      organization: @organization,
      status: :active,
      effective_from: Date.new(2024, 1, 1),
      ctc_minor: 60_000_00,
      currency: "INR",
      basic_minor: 30_000_00,
      hra_minor: 15_000_00
    )
    StatutoryPolicy.create!(
      organization: @organization,
      name: "India attendance policy",
      country_code: "IN",
      effective_from: Date.new(2024, 1, 1),
      status: :active,
      pf_enabled: true,
      pf_employee_rate: 12,
      pf_employer_rate: 12,
      pf_wage_ceiling_minor: 15_000_00,
      esic_enabled: false,
      pt_enabled: false,
      tds_enabled: false
    )
  end

  test "employee submissions are private, pending review and applied using their country's payroll policy" do
    employee_headers = login(@employee_user)
    post "/api/v1/attendance_records", params: {
      period: "2026-11",
      present_days: 26,
      lop_days: 4,
      compoff_days: 0
    }, headers: employee_headers, as: :json

    assert_response :created
    attendance_id = response.parsed_body.fetch("id")
    assert_equal "pending", response.parsed_body.fetch("status")
    assert_equal @employee.id, response.parsed_body.fetch("employee_id")

    run = PayrollRun.create!(organization: @organization, period: "2026-11", run_type: :regular)
    PayrollPreparationService.call(run)
    item = run.payroll_items.find_by!(employee: @employee)
    assert run.reload.exceptions?
    assert_equal "Attendance is awaiting HR approval", JSON.parse(item.calculation_trace).fetch("exception")

    post "/api/v1/attendance_records/#{attendance_id}/approve", headers: login(@hr), as: :json
    assert_response :success
    assert_equal "approved", response.parsed_body.fetch("status")

    PayrollPreparationService.call(run.reload)
    item = run.payroll_items.find_by!(employee: @employee)
    assert run.reload.draft?
    assert_equal 26, item.payable_days
    assert_equal 4, item.lop_days
    assert_equal 39_000_00, item.gross_minor
    assert_equal 1_800_00, JSON.parse(item.calculation_trace).fetch("employee_pf_minor")
    assert_equal "IN", JSON.parse(item.calculation_trace).fetch("employee_country_code")
  end

  test "employee cannot submit for another employee or review attendance" do
    other_employee = Employee.create!(
      organization: @organization,
      employee_number: "EMP-ATT-02",
      first_name: "Dev",
      last_name: "Shah",
      email: "dev-#{SecureRandom.hex(4)}@example.com",
      country_code: "IN",
      employment_status: :active
    )
    AttendanceRecord.create!(
      organization: @organization,
      employee: other_employee,
      period: "2026-11",
      present_days: 30,
      lop_days: 0,
      compoff_days: 0,
      status: :pending,
      source: "employee_self_service"
    )
    headers = login(@employee_user)

    get "/api/v1/attendance_records", headers: headers
    assert_response :success
    assert_empty response.parsed_body.fetch("data")

    get "/api/v1/payroll_runs", headers: headers
    assert_response :forbidden

    post "/api/v1/attendance_records", params: {
      employee_id: other_employee.id,
      period: "2026-11",
      present_days: 30,
      lop_days: 0,
      compoff_days: 0
    }, headers: headers, as: :json
    assert_response :created
    assert_equal @employee.id, response.parsed_body.fetch("employee_id")

    post "/api/v1/attendance_records/#{AttendanceRecord.find_by!(employee: other_employee).id}/approve", headers: headers, as: :json
    assert_response :forbidden
  end

  test "rejection requires a reason and employee can resubmit for review" do
    post "/api/v1/attendance_records", params: {
      period: "2026-11",
      present_days: 28,
      lop_days: 2,
      compoff_days: 0
    }, headers: login(@employee_user), as: :json
    attendance_id = response.parsed_body.fetch("id")
    hr_headers = login(@hr)

    post "/api/v1/attendance_records/#{attendance_id}/reject", headers: hr_headers, as: :json
    assert_response :conflict

    post "/api/v1/attendance_records/#{attendance_id}/reject", params: { review_notes: "Please correct the reported LOP days." }, headers: hr_headers, as: :json
    assert_response :success
    assert_equal "rejected", response.parsed_body.fetch("status")
    assert_equal "Please correct the reported LOP days.", response.parsed_body.fetch("review_notes")

    post "/api/v1/attendance_records", params: {
      period: "2026-11",
      present_days: 29,
      lop_days: 1,
      compoff_days: 0
    }, headers: login(@employee_user), as: :json
    assert_response :created
    assert_equal attendance_id, response.parsed_body.fetch("id")
    assert_equal "pending", response.parsed_body.fetch("status")
  end

  test "employee cannot submit attendance for a future payroll period" do
    post "/api/v1/attendance_records", params: {
      period: Date.current.next_month.strftime("%Y-%m"),
      present_days: 1,
      lop_days: 0,
      compoff_days: 0
    }, headers: login(@employee_user), as: :json

    assert_response :conflict
    assert_equal "Attendance cannot be submitted for a future period", response.parsed_body.dig("error", "message")
    assert_empty @employee.attendance_records
  end

  private

  def login(user)
    post "/api/v1/login", params: { email: user.email, password: "Password123!" }, as: :json
    { "Authorization" => "Bearer " + response.parsed_body.fetch(:token) }
  end
end
