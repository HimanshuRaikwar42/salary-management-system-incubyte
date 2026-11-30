require "rails_helper"

RSpec.describe Organization, type: :model do
  it "requires a valid two-letter country code and three-letter currency code" do
    organization = build(:organization, country_code: "I1", default_currency: "INR1")

    expect(organization).not_to be_valid
    expect(organization.errors.attribute_names).to include(:country_code, :default_currency)
  end
end
