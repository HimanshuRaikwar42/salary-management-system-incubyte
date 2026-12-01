require "rails_helper"

RSpec.describe BackgroundOperation, type: :model do
  it { is_expected.to belong_to(:organization) }
  it { is_expected.to belong_to(:actor).optional }
  it { is_expected.to belong_to(:resource).optional }
  it { is_expected.to validate_presence_of(:operation_type) }

  it "prevents duplicate active operations for the same resource and type" do
    organization = create(:organization)
    actor = create(:user, organization: organization, role: :admin)
    run = create(:payroll_run, organization: organization)

    create(:background_operation, organization: organization, actor: actor, resource: run, operation_type: "prepare_payroll", status: :queued)

    expect do
      described_class.enqueue!(operation_type: "prepare_payroll", organization: organization, actor: actor, resource: run)
    end.to raise_error(DomainError, "This operation is already in progress")
  end

  it "provides an active operation scope" do
    organization = create(:organization)
    queued = create(:background_operation, organization: organization, operation_type: "prepare_payroll", status: :queued)
    completed = create(:background_operation, organization: organization, operation_type: "prepare_payroll", status: :completed)

    expect(described_class.active).to include(queued)
    expect(described_class.active).not_to include(completed)
  end
end
