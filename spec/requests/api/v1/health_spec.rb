require "rails_helper"

RSpec.describe "Health API", type: :request do
  it "returns the application health payload without authentication" do
    get "/api/v1/health"

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq(
      "status" => "ok",
      "application" => "payroll-platform"
    )
  end
end
