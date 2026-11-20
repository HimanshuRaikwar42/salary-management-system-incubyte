require "test_helper"

class PayrollRunTest < ActiveSupport::TestCase
  setup do
    @organization = Organization.create!(name: "Test Org", country_code: "US", default_currency: "USD")
  end

  test "normalizes the period and enforces unique organization period run type" do
    PayrollRun.create!(organization: @organization, period: "2026-11", run_type: :regular)
    duplicate = PayrollRun.new(organization: @organization, period: "2026-11", run_type: :regular)

    assert_not duplicate.valid?
  end

  test "rejects an invalid period format" do
    run = PayrollRun.new(organization: @organization, period: "November")
    assert_not run.valid?
  end

  test "recalculates all aggregate totals from payroll items" do
    run = PayrollRun.create!(organization: @organization, period: "2026-11", run_type: :regular)
    employee = Employee.create!(organization: @organization, employee_number: "T-1", first_name: "Test", last_name: "Person", email: "test@example.com")
    PayrollItem.create!(payroll_run: run, employee: employee, period_days: 30, payable_days: 30, gross_minor: 10_000, deductions_minor: 2_000, employer_cost_minor: 11_000, net_minor: 8_000, currency: "USD")

    run.recalculate_totals!

    assert_equal 1, run.headcount
    assert_equal 10_000, run.gross_minor
    assert_equal 8_000, run.net_minor
  end
end
