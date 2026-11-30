require "rails_helper"

RSpec.describe User, type: :model do
  let(:organization) do
    create(:organization, name: "Auth Org", country_code: "US", default_currency: "USD")
  end

  subject(:user) { build(:user, organization: organization) }

  it { is_expected.to validate_presence_of(:email) }
  it { is_expected.to validate_uniqueness_of(:email).case_insensitive }

  it "creates and authenticates a valid HR password" do
    user = create(
      :user,
      organization: organization,
      email: "role-test@example.com",
      password: "Password123!",
      password_confirmation: "Password123!",
      role: :hr
    )

    expect(user).to be_valid_password("Password123!")
    expect(user).to be_hr
  end

  it "enforces role checks" do
    admin = create(
      :user,
      organization: organization,
      email: "admin-test@example.com",
      password: "Password123!",
      password_confirmation: "Password123!",
      role: :admin
    )

    expect(admin).to be_admin
    expect(admin).to be_can_manage_payroll
    expect(admin).not_to be_super_admin
  end
end
