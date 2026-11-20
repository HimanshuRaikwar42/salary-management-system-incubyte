require "test_helper"

class UserTest < ActiveSupport::TestCase
  setup do
    @organization = Organization.create!(name: "Auth Org", country_code: "US", default_currency: "USD")
  end

  test "creates and authenticates a valid HR password" do
    user = User.create!(organization: @organization, email: "role-test@example.com", password: "Password123!", password_confirmation: "Password123!", role: :hr)

    assert user.valid_password?("Password123!")
    assert user.hr?
  end

  test "enforces role checks" do
    admin = User.create!(organization: @organization, email: "admin-test@example.com", password: "Password123!", password_confirmation: "Password123!", role: :admin)

    assert admin.admin?
    assert admin.can_manage_payroll?
    assert_not admin.super_admin?
  end
end
