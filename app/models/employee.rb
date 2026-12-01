class Employee < ApplicationRecord
  belongs_to :organization
  belongs_to :manager, class_name: "Employee", optional: true

  enum :employment_status, { active: 0, on_leave: 1, separated: 2, suspended: 3 }

  has_one :salary_profile, dependent: :restrict_with_error
  has_many :salary_structures, dependent: :restrict_with_error
  has_many :attendance_records, dependent: :restrict_with_error
  has_many :payslips, dependent: :restrict_with_error
  has_many :payroll_items, dependent: :restrict_with_error
  has_one :user, dependent: :nullify

  validates :employee_number, presence: true, uniqueness: { scope: :organization_id }
  validates :first_name, :last_name, :email, :country_code, presence: true
  validates :country_code, format: { with: /\A[A-Z]{2}\z/ }
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }
  validate :manager_belongs_to_organization
  validate :employment_dates_are_ordered

  def name
    [ first_name, last_name ].compact_blank.join(" ")
  end

  before_validation :normalize_country_code

  private

  def normalize_country_code
    self.country_code = (country_code.presence || organization&.country_code)&.upcase
  end

  def manager_belongs_to_organization
    return if manager.nil? || manager.organization_id == organization_id

    errors.add(:manager, "must belong to the same organization")
  end

  def employment_dates_are_ordered
    if date_of_birth.present? && joining_date.present? && date_of_birth >= joining_date
      errors.add(:date_of_birth, "must be before the joining date")
    end
    if confirmation_date.present? && joining_date.present? && confirmation_date < joining_date
      errors.add(:confirmation_date, "must be on or after the joining date")
    end
    if separation_date.present? && joining_date.present? && separation_date < joining_date
      errors.add(:separation_date, "must be on or after the joining date")
    end
  end
end
