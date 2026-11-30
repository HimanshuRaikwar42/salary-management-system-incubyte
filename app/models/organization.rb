class Organization < ApplicationRecord
  enum :status, { active: 0, suspended: 1, archived: 2 }

  has_many :employees, dependent: :restrict_with_error
  has_many :users, dependent: :restrict_with_error
  has_many :salary_structures, dependent: :restrict_with_error
  has_many :payroll_runs, dependent: :restrict_with_error
  has_many :statutory_policies, dependent: :restrict_with_error
  has_many :audit_events, dependent: :nullify
  has_many :attendance_records, dependent: :restrict_with_error

  validates :name, :country_code, :default_currency, presence: true
  validates :name, uniqueness: true
  validates :country_code, format: { with: /\A[A-Z]{2}\z/ }, allow_blank: true
  validates :default_currency, format: { with: /\A[A-Z]{3}\z/ }, allow_blank: true

  before_validation :normalize_codes

  private

  def normalize_codes
    self.country_code = country_code&.upcase
    self.default_currency = default_currency&.upcase
  end
end
