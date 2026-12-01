require "rails_helper"

RSpec.describe PaymentBatch, type: :model do
  it { is_expected.to belong_to(:organization) }
  it { is_expected.to belong_to(:payroll_run) }
  it { is_expected.to belong_to(:created_by).optional }
  it { is_expected.to belong_to(:paid_by).optional }
  it { is_expected.to have_many(:payment_batch_items).dependent(:destroy) }
  it { is_expected.to validate_presence_of(:bank_format) }
  it { is_expected.to validate_length_of(:payment_reference).is_at_most(100) }

  it "allows one batch per payroll run" do
    run = create(:payroll_run)
    create(:payment_batch, payroll_run: run, organization: run.organization)

    duplicate = build(:payment_batch, payroll_run: run, organization: run.organization)
    expect(duplicate).not_to be_valid
  end

  it "allows a blank payment reference" do
    run = create(:payroll_run)
    batch = build(:payment_batch, payroll_run: run, organization: run.organization, payment_reference: "")

    expect(batch).to be_valid
  end
end
