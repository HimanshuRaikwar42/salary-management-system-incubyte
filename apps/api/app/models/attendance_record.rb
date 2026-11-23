class AttendanceRecord < ApplicationRecord
  belongs_to :organization
  belongs_to :employee
  belongs_to :attendance_import, optional: true

  validates :period, presence: true, format: { with: /\A\d{4}-\d{2}\z/ }
  validates :employee_id, uniqueness: { scope: :period }
  validates :present_days, :lop_days, :compoff_days, numericality: { greater_than_or_equal_to: 0 }
end
