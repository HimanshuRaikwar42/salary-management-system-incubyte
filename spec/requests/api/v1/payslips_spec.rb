require "rails_helper"

RSpec.describe "Payslips API", type: :request do
  let(:organization) { create(:organization) }
  let(:hr) { create(:user, organization: organization, role: :hr) }

  it "lists payslips with pagination metadata" do
    create_list(:payslip, 3, organization: organization)

    get "/api/v1/payslips", params: { organization_id: organization.id, page: 1, per_page: 2 }, headers: login(hr)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("data").length).to eq(2)
    expect(response.parsed_body.dig("meta", "total")).to eq(3)
  end

  it "filters payslips by period" do
    matching = create(:payslip, organization: organization, period: "2026-11")
    create(:payslip, organization: organization, period: "2026-10")

    get "/api/v1/payslips", params: { organization_id: organization.id, period: "2026-11" }, headers: login(hr)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("data").map { |item| item.fetch("id") }).to eq([ matching.id ])
  end

  it "returns a payslip detail and calculation trace" do
    payslip = create(:payslip, organization: organization)

    get "/api/v1/payslips/#{payslip.id}", headers: login(hr)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to include("id" => payslip.id, "period" => payslip.period)
    expect(response.parsed_body).to have_key("payroll_run")
  end

  it "does not expose another organization payslip" do
    other = create(:payslip, organization: create(:organization))

    get "/api/v1/payslips/#{other.id}", headers: login(hr)

    expect(response).to have_http_status(:not_found)
  end
end
