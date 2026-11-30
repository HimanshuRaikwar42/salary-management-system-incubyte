require "rails_helper"

RSpec.describe "Attendance submissions API", type: :request do
  let(:organization) do
    create(
      :organization,
      name: "Attendance Org #{SecureRandom.hex(4)}",
      country_code: "IN",
      default_currency: "INR"
    )
  end
  let(:employee) do
    create(
      :employee,
      organization: organization,
      employee_number: "EMP-ATT-01",
      first_name: "Maya",
      last_name: "Rao",
      email: "maya-#{SecureRandom.hex(4)}@example.com",
      country_code: "IN",
      employment_status: :active
    )
  end
  let(:employee_user) do
    create(
      :user,
      organization: organization,
      employee: employee,
      email: employee.email,
      password: "Password123!",
      password_confirmation: "Password123!",
      role: :employee
    )
  end
  let(:hr) do
    create(
      :user,
      organization: organization,
      email: "hr-#{SecureRandom.hex(4)}@example.com",
      password: "Password123!",
      password_confirmation: "Password123!",
      role: :hr
    )
  end

  before do
    create(:salary_profile, employee: employee, pf_applicable: true, esic_applicable: false)
    create(
      :salary_structure,
      employee: employee,
      organization: organization,
      status: :active,
      effective_from: Date.new(2024, 1, 1),
      ctc_minor: 60_000_00,
      currency: "INR",
      basic_minor: 30_000_00,
      hra_minor: 15_000_00
    )
    create(
      :statutory_policy,
      organization: organization,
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

  it "keeps employee submissions private and applies them using the employee's payroll policy" do
    post "/api/v1/attendance_records", params: {
      period: "2026-11",
      present_days: 26,
      lop_days: 4,
      compoff_days: 0
    }, headers: login(employee_user), as: :json

    expect(response).to have_http_status(:created)
    attendance_id = response.parsed_body.fetch("id")
    expect(response.parsed_body.fetch("status")).to eq("pending")
    expect(response.parsed_body.fetch("employee_id")).to eq(employee.id)

    run = create(:payroll_run, organization: organization, period: "2026-11", run_type: :regular)
    PayrollPreparationService.call(run)
    item = run.payroll_items.find_by!(employee: employee)
    expect(run.reload).to be_exceptions
    expect(JSON.parse(item.calculation_trace).fetch("exception")).to eq("Attendance is awaiting HR approval")

    post "/api/v1/attendance_records/#{attendance_id}/approve", headers: login(hr), as: :json
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("status")).to eq("approved")

    PayrollPreparationService.call(run.reload)
    item = run.payroll_items.find_by!(employee: employee)
    expect(run.reload).to be_draft
    expect(item.payable_days).to eq(26)
    expect(item.lop_days).to eq(4)
    expect(item.gross_minor).to eq(39_000_00)
    trace = JSON.parse(item.calculation_trace)
    expect(trace.fetch("employee_pf_minor")).to eq(1_800_00)
    expect(trace.fetch("employee_country_code")).to eq("IN")
  end

  it "prevents employees from submitting for another employee or reviewing attendance" do
    other_employee = create(
      :employee,
      organization: organization,
      employee_number: "EMP-ATT-02",
      first_name: "Dev",
      last_name: "Shah",
      email: "dev-#{SecureRandom.hex(4)}@example.com",
      country_code: "IN",
      employment_status: :active
    )
    other_record = create(
      :attendance_record,
      organization: organization,
      employee: other_employee,
      period: "2026-11",
      present_days: 30,
      lop_days: 0,
      compoff_days: 0,
      status: :pending,
      source: "employee_self_service"
    )
    headers = login(employee_user)

    get "/api/v1/attendance_records", headers: headers
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("data")).to be_empty

    get "/api/v1/payroll_runs", headers: headers
    expect(response).to have_http_status(:forbidden)

    post "/api/v1/attendance_records", params: {
      employee_id: other_employee.id,
      period: "2026-11",
      present_days: 30,
      lop_days: 0,
      compoff_days: 0
    }, headers: headers, as: :json
    expect(response).to have_http_status(:created)
    expect(response.parsed_body.fetch("employee_id")).to eq(employee.id)

    post "/api/v1/attendance_records/#{other_record.id}/approve", headers: headers, as: :json
    expect(response).to have_http_status(:forbidden)
  end

  it "requires a rejection reason and allows an employee to resubmit for review" do
    post "/api/v1/attendance_records", params: {
      period: "2026-11",
      present_days: 28,
      lop_days: 2,
      compoff_days: 0
    }, headers: login(employee_user), as: :json
    attendance_id = response.parsed_body.fetch("id")
    hr_headers = login(hr)

    post "/api/v1/attendance_records/#{attendance_id}/reject", headers: hr_headers, as: :json
    expect(response).to have_http_status(:conflict)

    post "/api/v1/attendance_records/#{attendance_id}/reject",
      params: { review_notes: "Please correct the reported LOP days." },
      headers: hr_headers,
      as: :json
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("status")).to eq("rejected")
    expect(response.parsed_body.fetch("review_notes")).to eq("Please correct the reported LOP days.")

    post "/api/v1/attendance_records", params: {
      period: "2026-11",
      present_days: 29,
      lop_days: 1,
      compoff_days: 0
    }, headers: login(employee_user), as: :json
    expect(response).to have_http_status(:created)
    expect(response.parsed_body.fetch("id")).to eq(attendance_id)
    expect(response.parsed_body.fetch("status")).to eq("pending")
  end

  it "rejects attendance submissions for future payroll periods" do
    post "/api/v1/attendance_records", params: {
      period: Date.current.next_month.strftime("%Y-%m"),
      present_days: 1,
      lop_days: 0,
      compoff_days: 0
    }, headers: login(employee_user), as: :json

    expect(response).to have_http_status(:conflict)
    expect(response.parsed_body.dig("error", "message")).to eq("Attendance cannot be submitted for a future period")
    expect(employee.attendance_records).to be_empty
  end
end
