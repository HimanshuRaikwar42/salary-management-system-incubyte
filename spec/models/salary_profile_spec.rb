require "rails_helper"

RSpec.describe SalaryProfile, type: :model do
  it { is_expected.to belong_to(:employee) }
  it { is_expected.to belong_to(:verified_by).optional }

  it "allows only one salary profile per employee" do
    employee = create(:employee)
    create(:salary_profile, employee: employee)

    expect(build(:salary_profile, employee: employee)).not_to be_valid
  end
end
