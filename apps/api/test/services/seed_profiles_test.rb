require "test_helper"
require Rails.root.join("db/seed_profiles")

class SeedProfilesTest < ActiveSupport::TestCase
  test "small profile creates exactly 1000 employees and replaces prior ACME seed data" do
    SeedProfiles.call(profile: "small")
    organization = Organization.find_by!(name: "ACME Global")

    assert_equal 1_000, organization.employees.count
    assert_equal 1_000, organization.employees.joins(:salary_profile).count
    assert_equal 1_000, organization.salary_structures.count
    assert_equal 1, organization.statutory_policies.active.count

    SeedProfiles.call(profile: "small")
    organization = Organization.find_by!(name: "ACME Global")

    assert_equal 1_000, organization.employees.count
  end

  test "unknown profile is rejected" do
    error = assert_raises(ArgumentError) { SeedProfiles.call(profile: "invalid") }

    assert_match(/small, medium, or large/, error.message)
  end
end
