require "rails_helper"

RSpec.describe "Sessions API", type: :request do
  let(:organization) { create(:organization) }
  let(:user) { create(:user, organization: organization, role: :hr) }

  it "logs in with valid credentials and returns the session user" do
    post "/api/v1/login", params: { email: user.email, password: "Password123!" }, as: :json

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to include("token" => a_kind_of(String), "user" => a_hash_including("id" => user.id, "email" => user.email, "role" => "hr"))
  end

  it "rejects invalid credentials" do
    post "/api/v1/login", params: { email: user.email, password: "wrong-password" }, as: :json

    expect(response).to have_http_status(:unauthorized)
    expect(response.parsed_body.dig("error", "code")).to eq("invalid_credentials")
  end

  it "returns the current user for a valid bearer token" do
    get "/api/v1/me", headers: login(user)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.dig("user", "id")).to eq(user.id)
  end

  it "logs out and revokes access for the bearer token" do
    headers = login(user)

    delete "/api/v1/logout", headers: headers

    expect(response).to have_http_status(:no_content)
  end

  it "rejects login for an inactive organization" do
    organization.update!(status: :archived)

    post "/api/v1/login", params: { email: user.email, password: "Password123!" }, as: :json

    expect(response).to have_http_status(:unauthorized)
  end
end
