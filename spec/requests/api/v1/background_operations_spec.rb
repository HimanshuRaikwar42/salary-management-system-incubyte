require "rails_helper"

RSpec.describe "Background operations API", type: :request do
  let(:organization) { create(:organization) }
  let(:hr) { create(:user, organization: organization, role: :hr) }

  it "returns an operation visible to the organization" do
    operation = create(:background_operation, organization: organization, status: :completed)

    get "/api/v1/background_operations/#{operation.id}", headers: login(hr)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to include("id" => operation.id, "status" => "completed")
  end

  it "does not return an operation from another organization" do
    other_operation = create(:background_operation, organization: create(:organization), status: :queued)

    get "/api/v1/background_operations/#{other_operation.id}", headers: login(hr)

    expect(response).to have_http_status(:not_found)
  end

  it "requires authentication" do
    operation = create(:background_operation, organization: organization)

    get "/api/v1/background_operations/#{operation.id}"

    expect(response).to have_http_status(:unauthorized)
  end
end
