class PayrollItem < ApplicationRecord
  belongs_to :payroll_run
  belongs_to :employee
  belongs_to :salary_structure, optional: true
  has_one :payslip, dependent: :destroy

  enum :status, { calculated: 0, exception: 1, adjusted: 2, paid: 3, failed: 4 }

  validates :period_days, numericality: { only_integer: true, greater_than_or_equal_to: 28, less_than_or_equal_to: 31 }
  validates :payable_days, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: :period_days }

  validate :net_matches_gross_and_deductions

  private

  def net_matches_gross_and_deductions
    errors.add(:net_minor, "must equal gross minus employee deductions") if net_minor != gross_minor - deductions_minor
  end
end
