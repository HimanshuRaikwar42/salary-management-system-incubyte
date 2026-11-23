class PaymentBatchItem < ApplicationRecord
  encrypts :account_number

  belongs_to :payment_batch
  belongs_to :payroll_item
  belongs_to :employee

  enum :status, { payable: 0, missing_bank: 1, held: 2, paid: 3, failed: 4 }
end
