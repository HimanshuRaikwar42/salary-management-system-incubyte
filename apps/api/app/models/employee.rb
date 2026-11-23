class Employee < ApplicationRecord
  belongs_to :organization
  belongs_to :manager, class_name: "Employee", optional: true

  enum :employment_status, { active: 0, on_leave: 1, separated: 2, suspended: 3 }

  has_one :salary_profile, dependent: :restrict_with_error
  has_many :salary_structures, dependent: :restrict_with_error
  has_many :attendance_records, dependent: :restrict_with_error
  has_many :payslips, dependent: :restrict_with_error

  validates :employee_number, presence: true, uniqueness: { scope: :organization_id }
  validates :email, presence: true

  def name
    [first_name, last_name].compact_blank.join(" ")
  end
end
