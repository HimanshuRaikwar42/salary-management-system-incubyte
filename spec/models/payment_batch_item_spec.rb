require "rails_helper"

RSpec.describe PaymentBatchItem, type: :model do
  it { is_expected.to belong_to(:payment_batch) }
  it { is_expected.to belong_to(:payroll_item) }
  it { is_expected.to belong_to(:employee) }

  it "supports payable and missing-bank statuses" do
    item = build(:payment_batch_item, status: :missing_bank)

    expect(item).to be_missing_bank
  end
end
