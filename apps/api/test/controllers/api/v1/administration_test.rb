require "test_helper"

class Api::V1::AdministrationTest < ActionDispatch::IntegrationTest
  setup do
    @organization = Organization.create!(
      name: "Administration Org #{SecureRandom.hex(4)}",
      country_code: "IN",
      default_currency: "INR"
    )
    @super_admin = User.create!(
      email: "superadmin-#{SecureRandom.hex(4)}@example.com",
      password: "Password123!",
      password_confirmation: "Password123!",
      role: :super_admin
    )
    @admin = User.create!(
      organization: @organization,
      email: "admin-#{SecureRandom.hex(4)}@example.com",
      password: "Password123!",
      password_confirmation: "Password123!",
      role: :admin
    )
    @hr = User.create!(
      organization: @organization,
      email: "hr-#{SecureRandom.hex(4)}@example.com",
      password: "Password123!",
      password_confirmation: "Password123!",
      role: :hr
    )
  end

  test "super admin creates organizations and provisions organization admins" do
    headers = login(@super_admin)
    post "/api/v1/organizations", params: {
      name: "New Country Operations",
      legal_name: "New Country Operations Ltd",
      country_code: "GB",
      default_currency: "GBP",
      city: "London",
      email: "payroll@example.co.uk"
    }, headers: headers, as: :json

    assert_response :created
    organization_id = response.parsed_body.fetch("id")
    post "/api/v1/users", params: {
      organization_id: organization_id,
      email: "new-admin@example.co.uk",
      role: "admin",
      password: "SecurePass123!"
    }, headers: headers, as: :json

    assert_response :created
    assert_equal organization_id, response.parsed_body.fetch("organization_id")
    assert_equal "admin", response.parsed_body.fetch("role")
  end

  test "organization admins can create HR users but cannot create other organizations or admins" do
    headers = login(@admin)
    post "/api/v1/users", params: {
      organization_id: @organization.id,
      email: "new-hr@example.com",
      role: "hr",
      password: "SecurePass123!"
    }, headers: headers, as: :json

    assert_response :created
    assert_equal @organization.id, response.parsed_body.fetch("organization_id")

    post "/api/v1/users", params: {
      organization_id: @organization.id,
      email: "unapproved-admin@example.com",
      role: "admin",
      password: "SecurePass123!"
    }, headers: headers, as: :json

    assert_response :conflict
    post "/api/v1/organizations", params: {
      name: "Blocked Organization",
      country_code: "US",
      default_currency: "USD"
    }, headers: headers, as: :json

    assert_response :forbidden
  end

  test "organization admins can provision an employee login linked to an active employee" do
    employee = Employee.create!(
      organization: @organization,
      employee_number: "EMP-SELF-01",
      first_name: "Sam",
      last_name: "Employee",
      email: "sam.employee@example.com",
      country_code: "IN",
      employment_status: :active
    )

    post "/api/v1/users", params: {
      organization_id: @organization.id,
      employee_id: employee.id,
      email: employee.email,
      role: "employee",
      password: "SecurePass123!"
    }, headers: login(@admin), as: :json

    assert_response :created
    assert_equal "employee", response.parsed_body.fetch("role")
    assert_equal employee.id, response.parsed_body.fetch("employee_id")
  end

  test "HR can create and update employees and view payroll-ready employee details" do
    headers = login(@hr)
    post "/api/v1/employees", params: {
      organization_id: @organization.id,
      employee_number: "EMP-DETAIL-01",
      first_name: "Katherine",
      last_name: "Johnson",
      email: "katherine@example.com",
      country_code: "GB",
      phone: "+44 7000 000000",
      department: "Engineering",
      designation: "Analyst",
      employment_type: "full_time",
      work_location: "London",
      salary_profile: {
        pf_applicable: true,
        esic_applicable: false,
        salary_account: true,
        account_name: "Katherine Johnson",
        encrypted_account_number: "123456789012",
        ifsc: "BANK0001234"
      }
    }, headers: headers, as: :json

    assert_response :created
    employee_id = response.parsed_body.fetch("id")
    assert_equal "GB", response.parsed_body.fetch("country_code")

    get "/api/v1/employees/#{employee_id}", headers: headers

    assert_response :success
    assert_equal "Engineering", response.parsed_body.fetch("department")
    assert_equal "********9012", response.parsed_body.dig("salary_profile", "account_number_masked")
    assert_equal @organization.name, response.parsed_body.dig("organization", "name")

    post "/api/v1/employees/#{employee_id}/verify_payroll_profile", headers: login(@admin), as: :json
    assert_response :success
    assert_equal "verified", response.parsed_body.fetch("status")

    patch "/api/v1/employees/#{employee_id}", params: {
      designation: "Senior Analyst",
      salary_profile: { ifsc: "BANK0009999" }
    }, headers: headers, as: :json
    assert_response :success
    assert_equal "Senior Analyst", response.parsed_body.fetch("designation")
    assert_equal "onboarding", @organization.employees.find(employee_id).salary_profile.status

    delete "/api/v1/employees/#{employee_id}", headers: headers
    assert_response :success
    assert_equal "separated", response.parsed_body.fetch("employment_status")
  end

  test "deactivated users cannot use a previously issued token" do
    hr_headers = login(@hr)
    delete "/api/v1/users/#{@hr.id}", headers: login(@admin)

    assert_response :success
    get "/api/v1/me", headers: hr_headers

    assert_response :unauthorized
    assert_equal "account_inactive", response.parsed_body.dig("error", "code")
  end

  test "HR cannot manage organizations or user access" do
    headers = login(@hr)
    get "/api/v1/users", headers: headers
    assert_response :forbidden
    post "/api/v1/organizations", params: {
      name: "Blocked Organization",
      country_code: "US",
      default_currency: "USD"
    }, headers: headers, as: :json
    assert_response :forbidden
  end

  private

  def login(user)
    post "/api/v1/login", params: { email: user.email, password: "Password123!" }, as: :json
    token = response.parsed_body.fetch(:token)
    { "Authorization" => "Bearer " + token }
  end
end
