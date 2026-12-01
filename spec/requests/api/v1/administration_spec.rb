require "rails_helper"

RSpec.describe "Administration API", type: :request do
  let(:organization) do
    create(
      :organization,
      name: "Administration Org #{SecureRandom.hex(4)}",
      country_code: "IN",
      default_currency: "INR"
    )
  end
  let(:super_admin) do
    create(
      :user,
      email: "superadmin-#{SecureRandom.hex(4)}@example.com",
      password: "Password123!",
      password_confirmation: "Password123!",
      role: :super_admin
    )
  end
  let(:admin) do
    create(
      :user,
      organization: organization,
      email: "admin-#{SecureRandom.hex(4)}@example.com",
      password: "Password123!",
      password_confirmation: "Password123!",
      role: :admin
    )
  end
  let(:hr) do
    create(
      :user,
      organization: organization,
      email: "hr-#{SecureRandom.hex(4)}@example.com",
      password: "Password123!",
      password_confirmation: "Password123!",
      role: :hr
    )
  end

  it "allows super admins to create organizations and provision organization admins" do
    headers = login(super_admin)
    post "/api/v1/organizations", params: {
      name: "New Country Operations",
      legal_name: "New Country Operations Ltd",
      country_code: "GB",
      default_currency: "GBP",
      city: "London",
      email: "payroll@example.co.uk"
    }, headers: headers, as: :json

    expect(response).to have_http_status(:created)
    organization_id = response.parsed_body.fetch("id")
    post "/api/v1/users", params: {
      organization_id: organization_id,
      email: "new-admin@example.co.uk",
      role: "admin",
      password: "SecurePass123!"
    }, headers: headers, as: :json

    expect(response).to have_http_status(:created)
    expect(response.parsed_body.fetch("organization_id")).to eq(organization_id)
    expect(response.parsed_body.fetch("role")).to eq("admin")
  end

  it "allows organization admins to create HR users but not organizations or other admins" do
    headers = login(admin)
    other_organization = create(:organization, name: "Other Administration Org")
    post "/api/v1/users", params: {
      organization_id: other_organization.id,
      email: "new-hr@example.com",
      role: "hr",
      password: "SecurePass123!"
    }, headers: headers, as: :json

    expect(response).to have_http_status(:created)
    expect(response.parsed_body.fetch("organization_id")).to eq(organization.id)

    post "/api/v1/users", params: {
      organization_id: organization.id,
      email: "unapproved-admin@example.com",
      role: "admin",
      password: "SecurePass123!"
    }, headers: headers, as: :json

    expect(response).to have_http_status(:conflict)
    post "/api/v1/organizations", params: {
      name: "Blocked Organization",
      country_code: "US",
      default_currency: "USD"
    }, headers: headers, as: :json

    expect(response).to have_http_status(:forbidden)
  end

  it "allows organization admins to provision an employee login linked to an active employee" do
    employee = create(
      :employee,
      organization: organization,
      employee_number: "EMP-SELF-01",
      first_name: "Sam",
      last_name: "Employee",
      email: "sam.employee@example.com",
      country_code: "IN",
      employment_status: :active
    )

    post "/api/v1/users", params: {
      organization_id: organization.id,
      employee_id: employee.id,
      email: employee.email,
      role: "employee",
      password: "SecurePass123!"
    }, headers: login(admin), as: :json

    expect(response).to have_http_status(:created)
    expect(response.parsed_body.fetch("role")).to eq("employee")
    expect(response.parsed_body.fetch("employee_id")).to eq(employee.id)
  end

  it "allows HR to manage employees and view payroll-ready employee details" do
    headers = login(hr)
    post "/api/v1/employees", params: {
      organization_id: organization.id,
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

    expect(response).to have_http_status(:created)
    employee_id = response.parsed_body.fetch("id")
    expect(response.parsed_body.fetch("country_code")).to eq("GB")

    get "/api/v1/employees/#{employee_id}", headers: headers

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("department")).to eq("Engineering")
    expect(response.parsed_body.dig("salary_profile", "account_number_masked")).to eq("********9012")
    expect(response.parsed_body.dig("organization", "name")).to eq(organization.name)

    post "/api/v1/employees/#{employee_id}/verify_payroll_profile", headers: login(admin), as: :json
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("status")).to eq("verified")

    patch "/api/v1/employees/#{employee_id}", params: {
      designation: "Senior Analyst",
      salary_profile: { ifsc: "BANK0009999" }
    }, headers: headers, as: :json
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("designation")).to eq("Senior Analyst")
    expect(organization.employees.find(employee_id).salary_profile.status).to eq("onboarding")

    delete "/api/v1/employees/#{employee_id}", headers: headers
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("employment_status")).to eq("separated")
  end

  it "rejects tokens belonging to deactivated users" do
    hr_headers = login(hr)
    delete "/api/v1/users/#{hr.id}", headers: login(admin)

    expect(response).to have_http_status(:ok)
    get "/api/v1/me", headers: hr_headers

    expect(response).to have_http_status(:unauthorized)
    expect(response.parsed_body.dig("error", "code")).to eq("account_inactive")
  end

  it "prevents HR from managing organizations or user access" do
    headers = login(hr)
    get "/api/v1/users", headers: headers
    expect(response).to have_http_status(:forbidden)

    post "/api/v1/organizations", params: {
      name: "Blocked Organization",
      country_code: "US",
      default_currency: "USD"
    }, headers: headers, as: :json
    expect(response).to have_http_status(:forbidden)
  end
end
