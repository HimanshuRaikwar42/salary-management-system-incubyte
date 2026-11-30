require "rails_helper"

RSpec.describe "Payroll lifecycle API", type: :request do
  let(:organization) do
    create(
      :organization,
      name: "Lifecycle Org #{SecureRandom.hex(4)}",
      country_code: "IN",
      default_currency: "INR"
    )
  end
  let(:admin) do
    create(
      :user,
      organization: organization,
      email: "admin-#{SecureRandom.hex(4)}@example.com",
      password: "Password123!",
      password_confirmation: "Password123!",
      role: :admin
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
  let(:employee) do
    create(
      :employee,
      organization: organization,
      employee_number: "EMP-200",
      first_name: "Grace",
      last_name: "Hopper",
      email: "grace@example.com",
      employment_status: :active
    )
  end

  before do
    create(
      :salary_profile,
      employee: employee,
      status: :verified,
      pf_applicable: true,
      salary_account: true,
      account_name: "Grace Hopper",
      encrypted_account_number: "998877665544",
      ifsc: "ICIC0000456"
    )
    create(
      :salary_structure,
      employee: employee,
      organization: organization,
      status: :active,
      effective_from: Date.new(2024, 1, 1),
      ctc_minor: 80_000_00,
      currency: "INR",
      basic_minor: 40_000_00,
      hra_minor: 20_000_00
    )
    create(
      :statutory_policy,
      organization: organization,
      name: "India statutory policy",
      country_code: "IN",
      effective_from: Date.new(2024, 1, 1),
      status: :active
    )
  end

  it "updates an existing active salary structure in place and still allows creating a new one" do
    structure = employee.salary_structures.find_by!(status: :active)

    patch "/api/v1/salary_structures/#{structure.id}", params: {
      ctc_minor: 9_000_000,
      basic_minor: 4_500_000,
      hra_minor: 2_000_000,
      appraisal_note: "Updated compensation"
    }, headers: login(hr), as: :json

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("id")).to eq(structure.id)
    expect(response.parsed_body.fetch("status")).to eq("active")
    expect(structure.reload.attributes).to include(
      "ctc_minor" => 9_000_000,
      "basic_minor" => 4_500_000,
      "hra_minor" => 2_000_000,
      "appraisal_note" => "Updated compensation"
    )

    post "/api/v1/salary_structures", params: {
      employee_id: employee.id,
      effective_from: "2027-01-01",
      ctc_minor: 10_000_000,
      basic_minor: 5_000_000,
      hra_minor: 2_500_000,
      currency: "INR"
    }, headers: login(hr), as: :json

    expect(response).to have_http_status(:created)
    expect(response.parsed_body.fetch("status")).to eq("pending")
    expect(response.parsed_body.fetch("id")).not_to eq(structure.id)
    expect(employee.salary_structures.count).to eq(2)
  end

  it "submits, approves, locks, exports, and pays a payroll run" do
    hr_headers = login(hr)
    run_id = prepare_payroll(hr_headers, period: "2026-11")

    get "/api/v1/payroll_runs",
      params: { organization_id: organization.id, page: 1, per_page: 1 },
      headers: hr_headers
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("data").map { |run| run.fetch("id") }).to eq([ run_id ])
    expect(response.parsed_body.dig("meta", "total")).to eq(1)
    expect(response.parsed_body.dig("summary", "run_count")).to eq(1)

    post "/api/v1/payroll_runs/#{run_id}/submit", headers: hr_headers, as: :json
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("status")).to eq("submitted")

    admin_headers = login(admin)
    post "/api/v1/payroll_runs/#{run_id}/approve", headers: admin_headers, as: :json
    expect(response).to have_http_status(:ok)
    perform_enqueued_jobs do
      post "/api/v1/payroll_runs/#{run_id}/lock", headers: admin_headers, as: :json
    end
    expect(response).to have_http_status(:accepted)
    operation_id = response.parsed_body.fetch("id")
    get "/api/v1/background_operations/#{operation_id}", headers: admin_headers
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("status")).to eq("completed")
    expect(PayrollRun.find(run_id)).to be_locked

    get "/api/v1/payslips", params: { organization_id: organization.id }, headers: admin_headers
    expect(response).to have_http_status(:ok)
    payslip_id = response.parsed_body.fetch("data").first.fetch("id")
    get "/api/v1/payslips/#{payslip_id}", headers: admin_headers
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.dig("organization", "name")).to eq(organization.name)
    expect(response.parsed_body.dig("employee", "country_code")).to eq("IN")
    expect(response.parsed_body.dig("calculation_trace", "employee_country_code")).to eq("IN")
    expect(response.parsed_body.dig("payroll_run", "period")).to eq("2026-11")

    get "/api/v1/payslips/#{payslip_id}/pdf", headers: admin_headers
    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("application/pdf")

    perform_enqueued_jobs do
      post "/api/v1/payment_batches",
        params: { payroll_run_id: run_id, organization_id: organization.id },
        headers: admin_headers,
        as: :json
    end
    expect(response).to have_http_status(:accepted)
    batch_id = PaymentBatch.find_by!(payroll_run_id: run_id).id

    get "/api/v1/payment_batches",
      params: { organization_id: organization.id, page: 1, per_page: 1 },
      headers: admin_headers
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("data").map { |batch| batch.fetch("id") }).to eq([ batch_id ])
    expect(response.parsed_body.dig("meta", "total")).to eq(1)

    get "/api/v1/payment_batches/#{batch_id}", params: { page: 1, per_page: 1 }, headers: admin_headers
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("items").length).to eq(1)
    expect(response.parsed_body.dig("meta", "total")).to eq(1)

    get "/api/v1/payment_batches/#{batch_id}/export", headers: admin_headers
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("ICIC0000456")

    post "/api/v1/payment_batches", params: { payroll_run_id: run_id }, headers: admin_headers, as: :json
    expect(response).to have_http_status(:conflict)

    perform_enqueued_jobs do
      post "/api/v1/payment_batches/#{batch_id}/pay",
        params: { payment_reference: "BANK-SETTLEMENT-01" },
        headers: admin_headers,
        as: :json
    end
    expect(response).to have_http_status(:accepted)
    batch = PaymentBatch.find(batch_id)
    expect(batch.status).to eq("paid")
    expect(batch.payment_reference).to eq("BANK-SETTLEMENT-01")

    get "/api/v1/audit_events",
      params: { organization_id: organization.id, event_action: "payroll_run.locked" },
      headers: admin_headers
    expect(response).to have_http_status(:ok)
    actions = response.parsed_body.fetch("data").map { |event| event.fetch("action") }
    expect(actions).to include("payroll_run.locked")
    expect(actions).to eq([ "payroll_run.locked" ])
  end

  it "refreshes missing bank items after payroll profiles are verified" do
    profile = employee.salary_profile
    profile.update!(status: :onboarding)
    run = create(:payroll_run, organization: organization, status: :locked)
    payroll_item = create(
      :payroll_item,
      payroll_run: run,
      employee: employee,
      gross_minor: 1_500_000,
      deductions_minor: 0,
      employer_cost_minor: 1_500_000,
      net_minor: 1_500_000,
      currency: "INR"
    )
    batch = PaymentBatch.create!(
      organization: organization,
      payroll_run: run,
      created_by: admin,
      status: :exported,
      bank_format: "neft_csv",
      currency: "INR",
      item_count: 1,
      payable_count: 0,
      total_minor: 0
    )
    batch_item = PaymentBatchItem.create!(
      payment_batch: batch,
      payroll_item: payroll_item,
      employee: employee,
      amount_minor: payroll_item.net_minor,
      account_name: employee.name,
      account_number_masked: "************",
      ifsc: nil,
      status: :missing_bank,
      failure_reason: "Missing verified bank details"
    )
    profile.update!(status: :verified)

    post "/api/v1/payment_batches/#{batch.id}/refresh_bank_details", headers: login(admin), as: :json

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to include(
      "payable_count" => 1,
      "missing_bank_count" => 0,
      "total_minor" => payroll_item.net_minor
    )
    expect(batch_item.reload).to have_attributes(
      status: "payable",
      account_name: "Grace Hopper",
      account_number: "998877665544",
      ifsc: "ICIC0000456",
      failure_reason: nil
    )
    expect(AuditEvent.order(:id).last.action).to eq("payment_batch.bank_details_refreshed")
  end

  it "only exposes missing bank refresh to administrators" do
    batch = PaymentBatch.create!(
      organization: organization,
      payroll_run: create(:payroll_run, organization: organization),
      bank_format: "neft_csv",
      currency: "INR",
      status: :exported
    )

    post "/api/v1/payment_batches/#{batch.id}/refresh_bank_details", headers: login(hr), as: :json

    expect(response).to have_http_status(:forbidden)
  end

  it "returns a pollable queued payroll preparation operation" do
    headers = login(hr)
    post "/api/v1/payroll_runs", params: { period: "2026-11" }, headers: headers, as: :json

    expect(response).to have_http_status(:accepted)
    operation_id = response.parsed_body.fetch("id")
    run_id = response.parsed_body.fetch("resource_id")
    expect(PayrollRun.find(run_id)).to be_processing

    get "/api/v1/background_operations/#{operation_id}", headers: headers
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("status")).to eq("queued")
    ProcessBackgroundOperationJob.perform_now(operation_id)
    get "/api/v1/background_operations/#{operation_id}", headers: headers
    expect(response.parsed_body.fetch("status")).to eq("completed")
    expect(PayrollRun.find(run_id)).not_to be_processing
  end

  it "prevents HR from approving payroll" do
    headers = login(hr)
    run_id = prepare_payroll(headers, period: "2026-11")
    post "/api/v1/payroll_runs/#{run_id}/submit", headers: headers, as: :json
    post "/api/v1/payroll_runs/#{run_id}/approve", headers: headers, as: :json

    expect(response).to have_http_status(:forbidden)
  end

  it "prevents HR from reading audit events" do
    get "/api/v1/audit_events", headers: login(hr)

    expect(response).to have_http_status(:forbidden)
  end

  it "prevents the payroll submitter from approving the same run" do
    headers = login(admin)
    run_id = prepare_payroll(headers, period: "2026-12")
    post "/api/v1/payroll_runs/#{run_id}/submit", headers: headers, as: :json
    expect(response).to have_http_status(:ok)

    post "/api/v1/payroll_runs/#{run_id}/approve", headers: headers, as: :json

    expect(response).to have_http_status(:conflict)
    expect(response.parsed_body.dig("error", "message")).to eq("The payroll submitter cannot approve the same run")
  end

  it "creates and activates a statutory policy" do
    headers = login(admin)
    post "/api/v1/statutory_policies", params: {
      organization_id: organization.id,
      name: "FY26",
      country_code: "IN",
      effective_from: "2026-04-01",
      pf_enabled: true,
      pf_employee_rate: 12
    }, headers: headers, as: :json

    expect(response).to have_http_status(:created)
    policy_id = response.parsed_body.fetch("id")
    post "/api/v1/statutory_policies/#{policy_id}/activate", headers: headers, as: :json

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("status")).to eq("active")
  end

  it "allows organization admins to edit, deactivate, and delete statutory policies" do
    policy = StatutoryPolicy.find_by!(organization: organization, country_code: "IN")
    headers = login(admin)

    patch "/api/v1/statutory_policies/#{policy.id}",
      params: { name: "Updated India policy", pf_employee_rate: 10 },
      headers: headers,
      as: :json
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("name")).to eq("Updated India policy")
    expect(response.parsed_body.fetch("pf_employee_rate")).to eq("10.0")
    expect(AuditEvent.order(:id).last.action).to eq("statutory_policy.updated")

    post "/api/v1/statutory_policies/#{policy.id}/deactivate", headers: headers, as: :json
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("status")).to eq("archived")
    expect(AuditEvent.order(:id).last.action).to eq("statutory_policy.deactivated")

    delete "/api/v1/statutory_policies/#{policy.id}", headers: headers
    expect(response).to have_http_status(:no_content)
    expect(StatutoryPolicy.exists?(policy.id)).to be(false)
    expect(AuditEvent.order(:id).last.action).to eq("statutory_policy.deleted")
  end

  it "prevents HR from editing, deactivating, or deleting statutory policies" do
    policy = StatutoryPolicy.find_by!(organization: organization, country_code: "IN")
    original_name = policy.name
    headers = login(hr)

    patch "/api/v1/statutory_policies/#{policy.id}",
      params: { name: "Unauthorized edit" },
      headers: headers,
      as: :json
    expect(response).to have_http_status(:forbidden)

    post "/api/v1/statutory_policies/#{policy.id}/deactivate", headers: headers, as: :json
    expect(response).to have_http_status(:forbidden)

    delete "/api/v1/statutory_policies/#{policy.id}", headers: headers
    expect(response).to have_http_status(:forbidden)
    expect(policy.reload.name).to eq(original_name)
    expect(policy).to be_active
  end

  it "allows super admins to edit statutory policies across organizations" do
    policy = StatutoryPolicy.find_by!(organization: organization, country_code: "IN")
    super_admin = create(
      :user,
      :super_admin,
      email: "policy-super-admin-#{SecureRandom.hex(4)}@example.com",
      password: "Password123!",
      password_confirmation: "Password123!"
    )

    patch "/api/v1/statutory_policies/#{policy.id}",
      params: { notes: "Reviewed by super admin" },
      headers: login(super_admin),
      as: :json

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("notes")).to eq("Reviewed by super admin")
  end

  it "archives only the preceding policy version in the same country when activating" do
    us_policy = create(
      :statutory_policy,
      organization: organization,
      name: "US policy",
      country_code: "US",
      effective_from: Date.new(2024, 1, 1),
      status: :active
    )
    headers = login(admin)
    post "/api/v1/statutory_policies", params: {
      organization_id: organization.id,
      name: "India FY 2027",
      country_code: "IN",
      effective_from: "2027-04-01"
    }, headers: headers, as: :json

    expect(response).to have_http_status(:created)
    policy_id = response.parsed_body.fetch("id")
    post "/api/v1/statutory_policies/#{policy_id}/activate", headers: headers, as: :json

    expect(response).to have_http_status(:ok)
    expect(us_policy.reload).to be_active
    india_policy = StatutoryPolicy.find_by!(name: "India statutory policy")
    expect(india_policy.status).to eq("archived")
    expect(india_policy.effective_to).to eq(Date.new(2027, 3, 31))
    expect(StatutoryPolicy.find(policy_id).status).to eq("active")
  end

  it "scopes attendance imports to the organization and reports rejected records" do
    headers = login(hr)
    perform_enqueued_jobs do
      post "/api/v1/attendance_imports", params: {
        organization_id: organization.id,
        period: "2026-11",
        source: "workday",
        records: [
          { employee_number: "EMP-200", present_days: 26, lop_days: 4, compoff_days: 0 },
          { employee_number: "NOT-IN-ORG", present_days: 30, lop_days: 0, compoff_days: 0 }
        ]
      }, headers: headers, as: :json
    end

    expect(response).to have_http_status(:accepted)
    import = AttendanceImport.order(:id).last
    expect(import.record_count).to eq(1)
    expect(import.error_count).to eq(1)
    expect(import.notes).to include("Row 2")

    get "/api/v1/attendance_records",
      params: { organization_id: organization.id, period: "2026-11" },
      headers: headers
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("data").map { |record| record.fetch("employee_number") }).to eq([ "EMP-200" ])
  end

  it "requires salary structure approval and preserves effective dates" do
    post "/api/v1/salary_structures", params: {
      organization_id: organization.id,
      employee_id: employee.id,
      effective_from: "2026-12-01",
      ctc_minor: 9_000_000,
      basic_minor: 4_500_000,
      hra_minor: 2_000_000,
      currency: "INR",
      status: "active"
    }, headers: login(hr), as: :json

    expect(response).to have_http_status(:created)
    structure_id = response.parsed_body.fetch("id")
    expect(response.parsed_body.fetch("status")).to eq("pending")

    post "/api/v1/salary_structures/#{structure_id}/approve", headers: login(admin), as: :json
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("status")).to eq("active")
    inactive_structure = employee.salary_structures.find_by!(status: :inactive)
    expect(inactive_structure.effective_to.to_s).to eq(Date.new(2026, 11, 30).to_s)
  end

  it "recalculates payroll after an exception is resolved" do
    employee.salary_structures.update_all(status: SalaryStructure.statuses[:inactive])
    hr_headers = login(hr)
    run_id = prepare_payroll(hr_headers, period: "2026-11")
    run = PayrollRun.find(run_id)
    expect(run.status).to eq("exceptions")
    expect(run.exception_count).to eq(1)

    employee.salary_structures.update_all(status: SalaryStructure.statuses[:active])
    perform_enqueued_jobs do
      post "/api/v1/payroll_runs/#{run_id}/recalculate", headers: hr_headers, as: :json
    end
    expect(response).to have_http_status(:accepted)
    run = PayrollRun.find(run_id)
    expect(run.status).to eq("draft")
    expect(run.exception_count).to eq(0)
    expect(run.headcount).to eq(1)
  end

  it "returns real payroll item pagination metadata" do
    20.times do |index|
      create(
        :employee,
        organization: organization,
        employee_number: format("EMP-%03d", index + 300),
        first_name: "Test",
        last_name: "Employee #{index}",
        email: "payroll-item-#{index}-#{SecureRandom.hex(3)}@example.com",
        employment_status: :active
      )
    end
    headers = login(hr)
    run_id = prepare_payroll(headers, period: "2026-11")

    get "/api/v1/payroll_runs/#{run_id}", params: { page: 2, per_page: 10 }, headers: headers

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("items").length).to eq(10)
    expect(response.parsed_body.fetch("item_count")).to eq(21)
    expect(response.parsed_body.dig("meta", "page")).to eq(2)
    expect(response.parsed_body.dig("meta", "total_pages")).to eq(3)
  end

  private

  def prepare_payroll(headers, period:)
    perform_enqueued_jobs do
      post "/api/v1/payroll_runs",
        params: { organization_id: organization.id, period: period },
        headers: headers,
        as: :json
    end
    expect(response).to have_http_status(:accepted)
    BackgroundOperation.find(response.parsed_body.fetch("id")).resource_id
  end
end
