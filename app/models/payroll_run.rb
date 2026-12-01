class PayrollRun < ApplicationRecord
  belongs_to :organization
  belongs_to :created_by, class_name: "Employee", optional: true
  belongs_to :approved_by, class_name: "Employee", optional: true
  belongs_to :submitted_by, class_name: "User", optional: true
  has_many :payroll_items, dependent: :restrict_with_error
  has_many :payment_batches, dependent: :restrict_with_error
  has_many :payslips, through: :payroll_items

  enum :run_type, { regular: 0, final_settlement: 1, correction: 2 }
  enum :status, { draft: 0, exceptions: 1, submitted: 2, approved: 3, locked: 4, paid: 5, voided: 6 }

  validates :period, presence: true, format: { with: /\A\d{4}-(0[1-9]|1[0-2])\z/ }
  validates :run_type, uniqueness: { scope: [ :organization_id, :period ] }

  def recalculate_totals!
    update!(
      headcount: payroll_items.count,
      gross_minor: payroll_items.sum(:gross_minor),
      deductions_minor: payroll_items.sum(:deductions_minor),
      employer_cost_minor: payroll_items.sum(:employer_cost_minor),
      net_minor: payroll_items.sum(:net_minor)
    )
  end

  def exception_count
    payroll_items.where(status: :exception).count
  end
end
