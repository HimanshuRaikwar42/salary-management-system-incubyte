class Organization < ApplicationRecord
  enum :status, { active: 0, suspended: 1, archived: 2 }

  has_many :employees, dependent: :restrict_with_error
  has_many :salary_structures, dependent: :restrict_with_error

  validates :name, presence: true, uniqueness: true
  validates :country_code, length: { is: 2 }, allow_blank: true
  validates :default_currency, length: { is: 3 }, allow_blank: true
end
