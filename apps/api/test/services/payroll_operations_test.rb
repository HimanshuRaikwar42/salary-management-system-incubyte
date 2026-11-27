require "test_helper"

class PayrollOperationsTest < ActiveSupport::TestCase
  setup do
    @organization = Organization.create!(name: "Ops Org #{SecureRandom.hex(4)}", country_code: "IN", default_currency: "INR")
    @employee = Employee.create!(organization: @organization, employee_number: "EMP-100", first_name: "Ada", last_name: "Lovelace", email: "ada@example.com", employment_status: :active)
    SalaryProfile.create!(employee: @employee, status: :verified, pf_applicable: true, esic_applicable: true, salary_account: true, account_name: "Ada Lovelace", encrypted_account_number: "123456789012", ifsc: "HDFC0001234")
    SalaryStructure.create!(employee: @employee, organization: @organization, status: :active, effective_from: Date.new(2024, 1, 1), ctc_minor: 60_000_00, currency: "INR", basic_minor: 30_000_00, hra_minor: 15_000_00)
    StatutoryPolicy.create!(organization: @organization, name: "IN PF", country_code: "IN", effective_from: Date.new(2024, 1, 1), status: :active, pf_enabled: true, pf_employee_rate: 12, pf_employer_rate: 12, pf_wage_ceiling_minor: 15_000_00, esic_enabled: false, pt_enabled: false, tds_enabled: false)
    @hr = User.create!(organization: @organization, email: "hr-#{SecureRandom.hex(4)}@example.com", password: "Password123!", password_confirmation: "Password123!", role: :hr)
    @actor = User.create!(organization: @organization, email: "admin-#{SecureRandom.hex(4)}@example.com", password: "Password123!", password_confirmation: "Password123!", role: :admin)
  end

  test "attendance import reduces payable days and payroll net pay" do
    Attendance::ImportService.call(
      organization: @organization,
      period: "2026-11",
      source: "workday",
      records: [ { employee_number: "EMP-100", present_days: 26, lop_days: 4, compoff_days: 0 } ],
      actor: @actor
    )

    run = PayrollRun.create!(organization: @organization, period: "2026-11", run_type: :regular)
    PayrollPreparationService.call(run)
    item = run.payroll_items.first

    assert_equal 0, item.exception? ? 1 : 0
    assert_equal 4, item.lop_days
    assert_equal 26, item.payable_days
    assert item.gross_minor < 45_000_00
  end

  test "submit approve lock generates payslip pdf and bank export" do
    run = PayrollRun.create!(organization: @organization, period: "2026-11", run_type: :regular)
    PayrollPreparationService.call(run)
    run.recalculate_totals!

    PayrollStateService.submit!(run, actor: @hr)
    PayrollStateService.approve!(run.reload, actor: @actor)
    PayrollStateService.lock!(run.reload, actor: @actor)

    assert run.reload.locked?
    payslip = Payslip.find_by(payroll_item: run.payroll_items.first)
    assert_not_nil payslip
    pdf = payslip.ensure_pdf!.pdf_data
    assert pdf.start_with?("%PDF")

    batch = PaymentBatchService.create!(payroll_run: run, actor: @actor)
    assert batch.exported?
    csv = BankExportService.render(batch)
    assert_includes csv, "HDFC0001234"
    assert_includes csv, "Ada Lovelace"
    batch_item = batch.payment_batch_items.first
    assert_equal "123456789012", batch_item.account_number
    encrypted_account = PaymentBatchItem.connection.select_value(
      "SELECT account_number FROM payment_batch_items WHERE id = #{batch_item.id}"
    )
    assert_not_equal "123456789012", encrypted_account
  end

  test "salary bank account numbers are encrypted at rest" do
    profile = @employee.salary_profile
    assert_equal "123456789012", profile.encrypted_account_number

    encrypted_value = SalaryProfile.connection.select_value(
      "SELECT encrypted_account_number FROM salary_profiles WHERE id = #{profile.id}"
    )
    assert_not_equal "123456789012", encrypted_value
    assert encrypted_value.include?('"p"')
  end

  test "payslips preserve organization and employee details from payroll lock" do
    organization_name = @organization.name
    employee_name = @employee.name
    run = PayrollRun.create!(organization: @organization, period: "2027-02", run_type: :regular)
    PayrollPreparationService.call(run)
    PayrollStateService.submit!(run, actor: @hr)
    PayrollStateService.approve!(run.reload, actor: @actor)
    PayrollStateService.lock!(run.reload, actor: @actor)
    payslip = Payslip.find_by!(payroll_item: run.payroll_items.first)

    @organization.update!(name: "Renamed Org")
    @employee.update!(first_name: "Changed")
    pdf = payslip.ensure_pdf!.pdf_data

    assert_includes payslip.reload.organization_snapshot, organization_name
    assert_includes payslip.employee_snapshot, employee_name.split.first
    assert pdf.start_with?("%PDF")
    assert_equal organization_name, JSON.parse(payslip.organization_snapshot).fetch("name")
    assert_equal employee_name.split.first, JSON.parse(payslip.employee_snapshot).fetch("first_name")
  end

  test "payslip PDFs render Unicode employee and organization names" do
    @organization.update!(name: "भारत Payroll")
    @employee.update!(first_name: "आरव", last_name: "शर्मा")

    run = PayrollRun.create!(organization: @organization, period: "2027-04", run_type: :regular)
    PayrollPreparationService.call(run)
    PayrollStateService.submit!(run, actor: @hr)
    PayrollStateService.approve!(run.reload, actor: @actor)
    PayrollStateService.lock!(run.reload, actor: @actor)

    payslip = Payslip.find_by!(payroll_item: run.payroll_items.first)
    pdf = payslip.ensure_pdf!.pdf_data

    assert pdf.start_with?("%PDF")
  end

  test "payslip download replaces PDFs generated by an older renderer" do
    run = PayrollRun.create!(organization: @organization, period: "2027-03", run_type: :regular)
    PayrollPreparationService.call(run)
    PayrollStateService.submit!(run, actor: @hr)
    PayrollStateService.approve!(run.reload, actor: @actor)
    PayrollStateService.lock!(run.reload, actor: @actor)
    payslip = Payslip.find_by!(payroll_item: run.payroll_items.first)
    payslip.update!(
      pdf_data: "%PDF-1.4\nold plain-text renderer",
      checksum: "old-renderer-checksum",
      generated_at: 1.day.ago,
      pdf_renderer_version: 0
    )

    refreshed = payslip.ensure_pdf!

    assert refreshed.pdf_data.start_with?("%PDF")
    assert_not_includes refreshed.pdf_data, "old plain-text renderer"
    assert_equal Payslip::PDF_RENDERER_VERSION, refreshed.pdf_renderer_version
    assert_equal Digest::SHA256.hexdigest(refreshed.pdf_data), refreshed.checksum
    assert_operator refreshed.generated_at, :>, 1.day.ago
  end

  test "cannot skip payroll approval" do
    run = PayrollRun.create!(organization: @organization, period: "2026-11", run_type: :regular)
    PayrollPreparationService.call(run)

    assert_raises(DomainError) { PayrollStateService.approve!(run, actor: @actor) }
  end

  test "uses the statutory policy matching each employee country" do
    @organization.update!(country_code: "US")
    @employee.update!(country_code: "IN")
    us_employee = Employee.create!(
      organization: @organization,
      employee_number: "EMP-101",
      first_name: "Grace",
      last_name: "Hopper",
      email: "grace@example.com",
      country_code: "US",
      employment_status: :active
    )
    SalaryProfile.create!(employee: us_employee, pf_applicable: true, esic_applicable: false)
    SalaryStructure.create!(
      employee: us_employee,
      organization: @organization,
      status: :active,
      effective_from: Date.new(2024, 1, 1),
      ctc_minor: 60_000_00,
      currency: "USD",
      basic_minor: 30_000_00,
      hra_minor: 15_000_00
    )
    us_policy = StatutoryPolicy.create!(
      organization: @organization,
      name: "US 8% policy",
      country_code: "US",
      effective_from: Date.new(2024, 1, 1),
      status: :active,
      pf_enabled: true,
      pf_employee_rate: 8,
      pf_employer_rate: 8,
      pf_wage_ceiling_minor: 0,
      esic_enabled: false,
      pt_enabled: false,
      tds_enabled: false
    )

    run = PayrollRun.create!(organization: @organization, period: "2026-12", run_type: :regular)
    PayrollPreparationService.call(run)
    india_item = run.payroll_items.find_by!(employee: @employee)
    us_item = run.payroll_items.find_by!(employee: us_employee)

    assert_equal 1_800_00, JSON.parse(india_item.calculation_trace).fetch("employee_pf_minor")
    assert_equal 2_400_00, JSON.parse(us_item.calculation_trace).fetch("employee_pf_minor")
    assert_equal us_policy.id, JSON.parse(us_item.calculation_trace).fetch("statutory_policy_id")
  end

  test "missing country policy creates a payroll exception rather than applying another country's rate" do
    @employee.update!(country_code: "CA")
    run = PayrollRun.create!(organization: @organization, period: "2027-01", run_type: :regular)
    PayrollPreparationService.call(run)

    item = run.payroll_items.find_by!(employee: @employee)
    assert run.reload.exceptions?
    assert_equal "exception", item.status
    assert_match "No active statutory policy for country CA", item.calculation_trace
  end
end
