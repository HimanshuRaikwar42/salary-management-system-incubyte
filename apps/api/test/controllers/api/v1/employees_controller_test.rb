require "test_helper"

class Api::V1::EmployeesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @organization = Organization.create!(name: "Pagination Org", country_code: "US", default_currency: "USD")
    User.create!(
      organization: @organization,
      email: "pagination@example.com",
      password: "Password123!",
      password_confirmation: "Password123!",
      role: :hr
    )
    post "/api/v1/login", params: { email: "pagination@example.com", password: "Password123!" }, as: :json
    @authorization_headers = { "Authorization" => "Bearer #{response.parsed_body.fetch("token")}" }

    21.times do |index|
      Employee.create!(
        organization: @organization,
        employee_number: format("EMP-%03d", index + 1),
        first_name: "Employee",
        last_name: format("%03d", index + 1),
        email: format("employee-%03d@example.com", index + 1)
      )
    end
  end

  test "returns page data and pagination metadata" do
    get "/api/v1/employees", params: { organization_id: @organization.id, page: 2, per_page: 10 }, headers: @authorization_headers

    assert_response :success
    body = response.parsed_body
    assert_equal 10, body.fetch("data").length
    assert_equal "EMP-011", body.dig("data", 0, "employee_number")
    assert_equal 2, body.dig("meta", "page")
    assert_equal 10, body.dig("meta", "per_page")
    assert_equal 21, body.dig("meta", "total")
    assert_equal 3, body.dig("meta", "total_pages")
  end

  test "search is applied before pagination" do
    get "/api/v1/employees", params: { organization_id: @organization.id, search: "EMP-021", per_page: 10 }, headers: @authorization_headers

    assert_response :success
    body = response.parsed_body
    assert_equal ["EMP-021"], body.fetch("data").map { |employee| employee.fetch("employee_number") }
    assert_equal 1, body.dig("meta", "total")
  end

  test "rejects invalid pagination values" do
    get "/api/v1/employees", params: { organization_id: @organization.id, page: 0, per_page: 101 }, headers: @authorization_headers

    assert_response :bad_request
    assert_equal "invalid_pagination", response.parsed_body.dig("error", "code")
  end
end
