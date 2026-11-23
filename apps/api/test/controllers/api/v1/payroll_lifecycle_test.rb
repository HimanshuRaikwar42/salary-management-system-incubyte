require "test_helper"

class Api::V1::PayrollLifecycleTest < ActionDispatch::IntegrationTest
  setup do
    @organization = Organization.create!(name: "Lifecycle Org #{SecureRandom.hex(4)}", country_code: "IN", default_currency: "INR")
    @admin = User.create!(organization: @organization, email: "admin-#{SecureRandom.hex(4)}@example.com", password: "Password123!", password_confirmation: "Password123!", role: :admin)
    @hr = User.create!(organization: @organization, email: "hr-#{SecureRandom.hex(4)}@example.com", password: "Password123!", password_confirmation: "Password123!", role: :hr)
    @employee = Employee.create!(organization: @organization, employee_number: "EMP-200", first_name: "Grace", last_name: "Hopper", email: "grace@example.com", employment_status: :active)
    SalaryProfile.create!(employee: @employee, status: :verified, pf_applicable: true, salary_account: true, account_name: "Grace Hopper", encrypted_account_number: "998877665544", ifsc: "ICIC0000456")
    SalaryStructure.create!(employee: @employee, organization: @organization, status: :active, effective_from: Date.new(2024, 1, 1), ctc_minor: 80_000_00, currency: "INR", basic_minor: 40_000_00, hra_minor: 20_000_00)
    StatutoryPolicy.create!(organization: @organization, name: "India statutory policy", country_code: "IN", effective_from: Date.new(2024, 1, 1), status: :active)
  end

  test "hr prepares and submits while admin approves locks and exports" do
    hr_headers = login(@hr)
    post "/api/v1/payroll_runs", params: { organization_id: @organization.id, period: "2026-11", run_type: "regular" }, headers: hr_headers, as: :json
    assert_response :created
    run_id = response.parsed_body.fetch("id")

    post "/api/v1/payroll_runs/#{run_id}/submit", headers: hr_headers, as: :json
    assert_response :success
    assert_equal "submitted", response.parsed_body.fetch("status")

    admin_headers = login(@admin)
    post "/api/v1/payroll_runs/#{run_id}/approve", headers: admin_headers, as: :json
    assert_response :success
    post "/api/v1/payroll_runs/#{run_id}/lock", headers: admin_headers, as: :json
    assert_response :success
    assert_equal "locked", response.parsed_body.fetch("status")

    get "/api/v1/payslips", params: { organization_id: @organization.id }, headers: admin_headers
    assert_response :success
    payslip_id = response.parsed_body.fetch("data").first.fetch("id")
    get "/api/v1/payslips/#{payslip_id}", headers: admin_headers
    assert_response :success
    assert_equal @organization.name, response.parsed_body.dig("organization", "name")
    assert_equal "IN", response.parsed_body.dig("employee", "country_code")
    assert_equal "IN", response.parsed_body.dig("calculation_trace", "employee_country_code")
    assert_equal "2026-11", response.parsed_body.dig("payroll_run", "period")

    get "/api/v1/payslips/#{payslip_id}/pdf", headers: admin_headers
    assert_response :success
    assert_equal "application/pdf", response.media_type

    post "/api/v1/payment_batches", params: { payroll_run_id: run_id, organization_id: @organization.id }, headers: admin_headers, as: :json
    assert_response :created
    batch_id = response.parsed_body.fetch("id")
    get "/api/v1/payment_batches/#{batch_id}/export", headers: admin_headers
    assert_response :success
    assert_includes response.body, "ICIC0000456"

    post "/api/v1/payment_batches", params: { payroll_run_id: run_id }, headers: admin_headers, as: :json
    assert_response :conflict

    post "/api/v1/payment_batches/#{batch_id}/pay", params: { payment_reference: "BANK-SETTLEMENT-01" }, headers: admin_headers, as: :json
    assert_response :success
    assert_equal "paid", response.parsed_body.fetch("status")
    assert_equal "BANK-SETTLEMENT-01", response.parsed_body.fetch("payment_reference")

    get "/api/v1/audit_events", params: { organization_id: @organization.id, event_action: "payroll_run.locked" }, headers: admin_headers
    assert_response :success
    actions = response.parsed_body.fetch("data").map { |event| event.fetch("action") }
    assert_includes actions, "payroll_run.locked"
    assert_equal ["payroll_run.locked"], actions
  end

  test "hr cannot approve payroll" do
    headers = login(@hr)
    post "/api/v1/payroll_runs", params: { period: "2026-11" }, headers: headers, as: :json
    run_id = response.parsed_body.fetch("id")
    post "/api/v1/payroll_runs/#{run_id}/submit", headers: headers, as: :json
    post "/api/v1/payroll_runs/#{run_id}/approve", headers: headers, as: :json
    assert_response :forbidden
  end

  test "hr cannot read audit events" do
    headers = login(@hr)

    get "/api/v1/audit_events", headers: headers

    assert_response :forbidden
  end

  test "payroll submitter cannot approve the same run" do
    headers = login(@admin)
    post "/api/v1/payroll_runs", params: { period: "2026-12" }, headers: headers, as: :json
    run_id = response.parsed_body.fetch("id")
    post "/api/v1/payroll_runs/#{run_id}/submit", headers: headers, as: :json
    assert_response :success

    post "/api/v1/payroll_runs/#{run_id}/approve", headers: headers, as: :json

    assert_response :conflict
    assert_equal "The payroll submitter cannot approve the same run", response.parsed_body.dig("error", "message")
  end

  test "creates and activates a statutory policy" do
    headers = login(@admin)
    post "/api/v1/statutory_policies", params: {
      organization_id: @organization.id,
      name: "FY26",
      country_code: "IN",
      effective_from: "2026-04-01",
      pf_enabled: true,
      pf_employee_rate: 12
    }, headers: headers, as: :json
    assert_response :created
    policy_id = response.parsed_body.fetch("id")
    post "/api/v1/statutory_policies/#{policy_id}/activate", headers: headers, as: :json
    assert_response :success
    assert_equal "active", response.parsed_body.fetch("status")
  end

  test "activating a policy archives only the preceding version in the same country" do
    us_policy = StatutoryPolicy.create!(
      organization: @organization,
      name: "US policy",
      country_code: "US",
      effective_from: Date.new(2024, 1, 1),
      status: :active
    )
    headers = login(@admin)
    post "/api/v1/statutory_policies", params: {
      organization_id: @organization.id,
      name: "India FY 2027",
      country_code: "IN",
      effective_from: "2027-04-01"
    }, headers: headers, as: :json
    assert_response :created
    policy_id = response.parsed_body.fetch("id")

    post "/api/v1/statutory_policies/#{policy_id}/activate", headers: headers, as: :json

    assert_response :success
    assert us_policy.reload.active?
    india_policy = StatutoryPolicy.find_by!(name: "India statutory policy")
    assert_equal "archived", india_policy.status
    assert_equal Date.new(2027, 3, 31), india_policy.effective_to
    assert_equal "active", StatutoryPolicy.find(policy_id).status
  end

  test "attendance imports are organization-scoped and report rejected records" do
    headers = login(@hr)
    post "/api/v1/attendance_imports", params: {
      organization_id: @organization.id,
      period: "2026-11",
      source: "workday",
      records: [
        { employee_number: "EMP-200", present_days: 26, lop_days: 4, compoff_days: 0 },
        { employee_number: "NOT-IN-ORG", present_days: 30, lop_days: 0, compoff_days: 0 }
      ]
    }, headers: headers, as: :json

    assert_response :created
    assert_equal 1, response.parsed_body.fetch("record_count")
    assert_equal 1, response.parsed_body.fetch("error_count")
    assert_includes response.parsed_body.fetch("notes"), "Row 2"

    get "/api/v1/attendance_records", params: { organization_id: @organization.id, period: "2026-11" }, headers: headers
    assert_response :success
    assert_equal ["EMP-200"], response.parsed_body.fetch("data").map { |record| record.fetch("employee_number") }
  end

  test "salary structures require approval and preserve effective dates" do
    hr_headers = login(@hr)
    post "/api/v1/salary_structures", params: {
      organization_id: @organization.id,
      employee_id: @employee.id,
      effective_from: "2026-12-01",
      ctc_minor: 9_000_000,
      basic_minor: 4_500_000,
      hra_minor: 2_000_000,
      currency: "INR",
      status: "active"
    }, headers: hr_headers, as: :json

    assert_response :created
    structure_id = response.parsed_body.fetch("id")
    assert_equal "pending", response.parsed_body.fetch("status")

    admin_headers = login(@admin)
    post "/api/v1/salary_structures/#{structure_id}/approve", headers: admin_headers, as: :json

    assert_response :success
    assert_equal "active", response.parsed_body.fetch("status")
    assert_equal Date.new(2026, 11, 30).to_s, @employee.salary_structures.find_by!(status: :inactive).effective_to.to_s
  end

  test "recalculates payroll after an exception is resolved" do
    @employee.salary_structures.update_all(status: SalaryStructure.statuses[:inactive])
    hr_headers = login(@hr)
    post "/api/v1/payroll_runs", params: { period: "2026-11" }, headers: hr_headers, as: :json
    assert_response :created
    run_id = response.parsed_body.fetch("id")
    assert_equal "exceptions", response.parsed_body.fetch("status")
    assert_equal 1, response.parsed_body.fetch("exception_count")

    @employee.salary_structures.update_all(status: SalaryStructure.statuses[:active])
    post "/api/v1/payroll_runs/#{run_id}/recalculate", headers: hr_headers, as: :json
    assert_response :success
    assert_equal "draft", response.parsed_body.fetch("status")
    assert_equal 0, response.parsed_body.fetch("exception_count")
    assert_equal 1, response.parsed_body.fetch("headcount")
  end

  test "payroll run detail returns real item pagination metadata" do
    20.times do |index|
      Employee.create!(
        organization: @organization,
        employee_number: format("EMP-%03d", index + 300),
        first_name: "Test",
        last_name: "Employee #{index}",
        email: "payroll-item-#{index}-#{SecureRandom.hex(3)}@example.com",
        employment_status: :active
      )
    end
    headers = login(@hr)
    post "/api/v1/payroll_runs", params: { period: "2026-11" }, headers: headers, as: :json
    run_id = response.parsed_body.fetch("id")

    get "/api/v1/payroll_runs/#{run_id}", params: { page: 2, per_page: 10 }, headers: headers

    assert_response :success
    assert_equal 10, response.parsed_body.fetch("items").length
    assert_equal 21, response.parsed_body.fetch("item_count")
    assert_equal 2, response.parsed_body.dig("meta", "page")
    assert_equal 3, response.parsed_body.dig("meta", "total_pages")
  end

  private

  def login(user)
    post "/api/v1/login", params: { email: user.email, password: "Password123!" }, as: :json
    { "Authorization" => "Bearer #{response.parsed_body.fetch("token")}" }
  end
end
