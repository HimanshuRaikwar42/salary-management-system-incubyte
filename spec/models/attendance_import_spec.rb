require "rails_helper"

RSpec.describe AttendanceImport, type: :model do
  it { is_expected.to belong_to(:organization) }
  it { is_expected.to belong_to(:created_by).optional }
  it { is_expected.to have_many(:attendance_records).dependent(:nullify) }
  it { is_expected.to validate_presence_of(:source) }

  it "rejects invalid periods" do
    expect(build(:attendance_import, period: "2026-13")).not_to be_valid
  end
end
