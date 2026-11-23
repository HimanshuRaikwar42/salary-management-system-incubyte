class SalaryProfile < ApplicationRecord
  encrypts :encrypted_account_number

  belongs_to :employee
  belongs_to :verified_by, class_name: "Employee", optional: true

  enum :status, { onboarding: 0, verified: 1, hold: 2, final_settlement: 3 }

  validates :employee_id, uniqueness: true
end
