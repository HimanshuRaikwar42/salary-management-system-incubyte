require "rails_helper"

RSpec.describe "Audit events API", type: :request do
  let(:organization) { create(:organization) }
  let(:admin) { create(:user, organization: organization, role: :admin) }

  it "returns filtered, paginated audit events for an admin" do
    older = create(:audit_event, organization: organization, actor: admin, action: "employee.updated", subject_type: "Employee", created_at: 2.days.ago)
    create(:audit_event, organization: organization, actor: admin, action: "employee.created", subject_type: "Employee", created_at: 1.day.ago)
    create(:audit_event, organization: create(:organization), action: "employee.updated", subject_type: "Employee")

    get "/api/v1/audit_events",
      params: { event_action: "employee.updated", subject_type: "Employee", page: 1, per_page: 1 },
      headers: login(admin)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("data").map { |event| event.fetch("id") }).to eq([ older.id ])
    expect(response.parsed_body.fetch("data").first.fetch("actor_email")).to eq(admin.email)
    expect(response.parsed_body.dig("meta", "total")).to eq(1)
  end

  it "rejects HR access" do
    hr = create(:user, organization: organization, role: :hr)

    get "/api/v1/audit_events", headers: login(hr)

    expect(response).to have_http_status(:forbidden)
  end

  it "rejects invalid pagination" do
    get "/api/v1/audit_events",
      params: { page: 0, per_page: 25 },
      headers: login(admin)

    expect(response).to have_http_status(:bad_request)
    expect(response.parsed_body.dig("error", "code")).to eq("invalid_pagination")
  end
end
