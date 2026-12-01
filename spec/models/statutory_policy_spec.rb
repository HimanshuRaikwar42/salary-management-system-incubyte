require "rails_helper"

RSpec.describe StatutoryPolicy, type: :model do
  it { is_expected.to belong_to(:organization) }
  it { is_expected.to validate_presence_of(:name) }
  it { is_expected.to validate_presence_of(:effective_from) }

  it "normalizes country codes to uppercase" do
    policy = build(:statutory_policy, country_code: "in")

    policy.valid?

    expect(policy.country_code).to eq("IN")
  end

  it "rejects an effective end before the effective start" do
    policy = build(:statutory_policy, effective_from: Date.new(2026, 4, 1), effective_to: Date.new(2026, 3, 31))

    expect(policy).not_to be_valid
  end

  it "rejects overlapping active policies for the same organization and country" do
    organization = create(:organization, country_code: "IN")
    create(:statutory_policy, organization: organization, country_code: "IN", effective_from: Date.new(2026, 1, 1), effective_to: nil, status: :active)

    overlapping = build(:statutory_policy, organization: organization, country_code: "IN", effective_from: Date.new(2026, 6, 1), effective_to: nil, status: :active)

    expect(overlapping).not_to be_valid
  end

  it "finds the current policy for an effective date" do
    organization = create(:organization, country_code: "US")
    policy = create(:statutory_policy, organization: organization, country_code: "US", effective_from: Date.new(2026, 1, 1), status: :active)

    expect(described_class.current_for(organization, Date.new(2026, 6, 1), "US")).to eq(policy)
  end
end
