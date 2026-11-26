require "rails_helper"

RSpec.describe "Employees API", type: :request do
  let(:organization) do
    create(:organization, name: "Pagination Org", country_code: "US", default_currency: "USD")
  end
  let(:authorization_headers) do
    user = create(
      :user,
      organization: organization,
      email: "pagination@example.com",
      password: "Password123!",
      password_confirmation: "Password123!",
      role: :hr
    )
    login(user)
  end

  before do
    21.times do |index|
      create(
        :employee,
        organization: organization,
        employee_number: format("EMP-%03d", index + 1),
        first_name: "Employee",
        last_name: format("%03d", index + 1),
        email: format("employee-%03d@example.com", index + 1)
      )
    end
  end

  it "returns page data and pagination metadata" do
    get "/api/v1/employees",
      params: { organization_id: organization.id, page: 2, per_page: 10 },
      headers: authorization_headers

    expect(response).to have_http_status(:ok)
    body = response.parsed_body
    expect(body.fetch("data").length).to eq(10)
    expect(body.dig("data", 0, "employee_number")).to eq("EMP-011")
    expect(body.dig("meta", "page")).to eq(2)
    expect(body.dig("meta", "per_page")).to eq(10)
    expect(body.dig("meta", "total")).to eq(21)
    expect(body.dig("meta", "total_pages")).to eq(3)
  end

  it "applies search before pagination" do
    get "/api/v1/employees",
      params: { organization_id: organization.id, search: "EMP-021", per_page: 10 },
      headers: authorization_headers

    expect(response).to have_http_status(:ok)
    body = response.parsed_body
    expect(body.fetch("data").map { |employee| employee.fetch("employee_number") }).to eq([ "EMP-021" ])
    expect(body.dig("meta", "total")).to eq(1)
  end

  it "rejects invalid pagination values" do
    get "/api/v1/employees",
      params: { organization_id: organization.id, page: 0, per_page: 101 },
      headers: authorization_headers

    expect(response).to have_http_status(:bad_request)
    expect(response.parsed_body.dig("error", "code")).to eq("invalid_pagination")
  end
end
