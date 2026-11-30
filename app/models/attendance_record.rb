class AttendanceRecord < ApplicationRecord
  belongs_to :organization
  belongs_to :employee
  belongs_to :attendance_import, optional: true
  belongs_to :submitted_by, class_name: "User", optional: true
  belongs_to :reviewed_by, class_name: "User", optional: true

  enum :status, { rejected: 0, approved: 1, pending: 2 }

  validates :period, presence: true, format: { with: /\A\d{4}-(0[1-9]|1[0-2])\z/ }
  validates :employee_id, uniqueness: { scope: :period }
  validates :present_days, :lop_days, :compoff_days, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 31 }
  validate :employee_belongs_to_organization
  validate :attendance_days_fit_period

  private

  def employee_belongs_to_organization
    return if employee.nil? || employee.organization_id == organization_id

    errors.add(:employee, "must belong to the same organization")
  end

  def attendance_days_fit_period
    return unless period.is_a?(String) && period.match?(/\A\d{4}-(0[1-9]|1[0-2])\z/)

    date = Date.strptime(period, "%Y-%m")
    return if present_days.to_d + lop_days.to_d <= Time.days_in_month(date.month, date.year)

    errors.add(:base, "Present and loss-of-pay days exceed the days in the period")
  end
end
