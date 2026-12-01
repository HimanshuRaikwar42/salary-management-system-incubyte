require "rails_helper"

RSpec.describe "Organizations API", type: :request do
  let(:organization) { create(:organization, name: "Scoped Organization", country_code: "US", default_currency: "USD") }
  let(:super_admin) { create(:user, :super_admin) }
  let(:admin) { create(:user, :admin, organization: organization) }

  it "lists organizations visible to a super admin" do
    organization
    create(:organization, name: "Second Organization")

    get "/api/v1/organizations", headers: login(super_admin)

    expect(response).to have_http_status(:ok)
    organization_ids = response.parsed_body.fetch("data").map { |item| item.fetch("id") }
    expect(organization_ids).to include(organization.id)
  end

  it "limits organization lists to the admin organization" do
    another = create(:organization)

    get "/api/v1/organizations", headers: login(admin)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("data").map { |item| item.fetch("id") }).to eq([ organization.id ])
  end

  it "returns organization detail counts" do
    create(:employee, organization: organization)
    create(:payroll_run, organization: organization)

    get "/api/v1/organizations/#{organization.id}", headers: login(admin)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to include("employee_count" => 1, "payroll_run_count" => 1)
  end

  it "allows only super admins to create organizations" do
    post "/api/v1/organizations", params: {
      name: "New Organization", country_code: "GB", default_currency: "GBP"
    }, headers: login(admin), as: :json

    expect(response).to have_http_status(:forbidden)
  end

  it "archives an organization for a super admin" do
    delete "/api/v1/organizations/#{organization.id}", headers: login(super_admin)

    expect(response).to have_http_status(:ok)
    expect(organization.reload).to be_archived
  end
end
