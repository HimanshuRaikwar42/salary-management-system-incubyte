require "rails_helper"

RSpec.describe Employee, type: :model do
  it "requires country codes to contain two letters" do
    employee = build(:employee, country_code: "I1")

    expect(employee).not_to be_valid
    expect(employee.errors.attribute_names).to include(:country_code)
  end

  it "requires employment dates to follow a valid timeline" do
    employee = build(
      :employee,
      joining_date: Date.new(2026, 1, 10),
      confirmation_date: Date.new(2026, 1, 9),
      separation_date: Date.new(2026, 1, 8),
      date_of_birth: Date.new(2026, 1, 10)
    )

    expect(employee).not_to be_valid
    expect(employee.errors.attribute_names).to include(:date_of_birth, :confirmation_date, :separation_date)
  end
end
