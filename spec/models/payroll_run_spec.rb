require "rails_helper"

RSpec.describe PayrollRun, type: :model do
  let(:organization) do
    create(:organization, name: "Test Org", country_code: "US", default_currency: "USD")
  end

  subject(:payroll_run) { build(:payroll_run, organization: organization) }

  it { is_expected.to validate_presence_of(:period) }
  it { is_expected.to belong_to(:organization) }
  it { is_expected.to have_many(:payroll_items) }

  it "normalizes the period and enforces unique organization period run type" do
    create(:payroll_run, organization: organization, period: "2026-11", run_type: :regular)
    duplicate = build(:payroll_run, organization: organization, period: "2026-11", run_type: :regular)

    expect(duplicate).not_to be_valid
  end

  it "rejects an invalid period format" do
    run = build(:payroll_run, organization: organization, period: "November")

    expect(run).not_to be_valid
  end

  it "rejects a period with an invalid month" do
    run = build(:payroll_run, organization: organization, period: "2026-13")

    expect(run).not_to be_valid
    expect(run.errors.attribute_names).to include(:period)
  end

  it "recalculates all aggregate totals from payroll items" do
    run = create(:payroll_run, organization: organization, period: "2026-11", run_type: :regular)
    employee = create(
      :employee,
      organization: organization,
      employee_number: "T-1",
      first_name: "Test",
      last_name: "Person",
      email: "test@example.com"
    )
    create(
      :payroll_item,
      payroll_run: run,
      employee: employee,
      period_days: 30,
      payable_days: 30,
      gross_minor: 10_000,
      deductions_minor: 2_000,
      employer_cost_minor: 11_000,
      net_minor: 8_000,
      currency: "USD"
    )

    run.recalculate_totals!

    expect(run.headcount).to eq(1)
    expect(run.gross_minor).to eq(10_000)
    expect(run.net_minor).to eq(8_000)
  end
end
