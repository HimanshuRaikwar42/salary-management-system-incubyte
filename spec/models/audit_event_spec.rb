require "rails_helper"

RSpec.describe AuditEvent, type: :model do
  it { is_expected.to belong_to(:organization).optional }
  it { is_expected.to belong_to(:actor).optional }
  it { is_expected.to validate_presence_of(:action) }

  it "orders recent events newest first" do
    older = create(:audit_event, action: "older", created_at: 2.days.ago)
    newer = create(:audit_event, action: "newer", created_at: 1.day.ago)

    expect(described_class.recent.first).to eq(newer)
    expect(described_class.recent.last).to eq(older)
  end
end
