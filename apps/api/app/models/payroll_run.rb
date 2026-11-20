class PayrollRun < ApplicationRecord
  belongs_to :organization
  belongs_to :created_by, class_name: "Employee", optional: true
  belongs_to :approved_by, class_name: "Employee", optional: true
  has_many :payroll_items, dependent: :restrict_with_error

  enum :run_type, { regular: 0, final_settlement: 1, correction: 2 }
  enum :status, { draft: 0, exceptions: 1, submitted: 2, approved: 3, locked: 4, paid: 5, voided: 6 }

  validates :period, presence: true, format: { with: /\A\d{4}-\d{2}\z/ }
  validates :run_type, uniqueness: { scope: [:organization_id, :period] }

  def recalculate_totals!
    update!(
      headcount: payroll_items.count,
      gross_minor: payroll_items.sum(:gross_minor),
      deductions_minor: payroll_items.sum(:deductions_minor),
      employer_cost_minor: payroll_items.sum(:employer_cost_minor),
      net_minor: payroll_items.sum(:net_minor)
    )
  end

  def lock!(approver:)
    raise "Payroll has item exceptions" unless payroll_items.where(status: :exception).none?
    raise "Payroll must be approved before locking" unless approved?

    update!(locked_at: Time.current, approved_by: approver, status: :locked)
  end
end
