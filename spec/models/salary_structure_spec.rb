require "rails_helper"

RSpec.describe SalaryStructure, type: :model do
  it "requires positive CTC and prevents active structures from overlapping" do
    organization = create(:organization)
    employee = create(:employee, organization: organization)
    active_structure = create(:salary_structure, organization: organization, employee: employee)
    overlapping = build(
      :salary_structure,
      organization: organization,
      employee: employee,
      effective_from: active_structure.effective_from + 1.year,
      ctc_minor: 0
    )

    expect(overlapping).not_to be_valid
    expect(overlapping.errors.attribute_names).to include(:ctc_minor, :effective_from)
  end

  it "requires the employee and salary structure to belong to the same organization" do
    employee = create(:employee)
    another_organization = create(:organization)
    structure = build(:salary_structure, organization: another_organization, employee: employee)

    expect(structure).not_to be_valid
    expect(structure.errors.attribute_names).to include(:employee)
  end
end
