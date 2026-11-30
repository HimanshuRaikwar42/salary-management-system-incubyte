require "rails_helper"

RSpec.describe AttendanceRecord, type: :model do
  it "rejects attendance totals beyond the number of days in the month" do
    attendance = build(
      :attendance_record,
      period: "2026-02",
      present_days: 28,
      lop_days: 1
    )

    expect(attendance).not_to be_valid
    expect(attendance.errors[:base]).to be_present
  end
end
