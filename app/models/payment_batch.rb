class PaymentBatch < ApplicationRecord
  belongs_to :organization
  belongs_to :payroll_run
  belongs_to :created_by, class_name: "User", optional: true
  belongs_to :paid_by, class_name: "User", optional: true
  has_many :payment_batch_items, dependent: :destroy

  enum :status, { draft: 0, generated: 1, exported: 2, paid: 3, failed: 4 }

  validates :bank_format, presence: true
  validates :payroll_run_id, uniqueness: true
  validates :payment_reference, length: { maximum: 100 }, allow_blank: true
end
