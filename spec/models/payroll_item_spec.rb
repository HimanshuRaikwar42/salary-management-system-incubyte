require "rails_helper"

RSpec.describe PayrollItem, type: :model do
  it { is_expected.to belong_to(:payroll_run) }
  it { is_expected.to belong_to(:employee) }
  it { is_expected.to belong_to(:salary_structure).optional }
  it { is_expected.to have_one(:payslip).dependent(:destroy) }

  it "validates period and payable day limits" do
    item = build(:payroll_item, period_days: 27, payable_days: 31)

    expect(item).not_to be_valid
    expect(item.errors[:period_days]).to be_present
    expect(item.errors[:payable_days]).to be_present
  end

  it "validates that net pay equals gross pay minus deductions" do
    item = build(:payroll_item, gross_minor: 10_000, deductions_minor: 2_000, net_minor: 7_000)

    expect(item).not_to be_valid
    expect(item.errors[:net_minor]).to include("must equal gross minus employee deductions")
  end
end
