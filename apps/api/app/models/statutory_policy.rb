class StatutoryPolicy < ApplicationRecord
  belongs_to :organization

  enum :status, { draft: 0, active: 1, archived: 2 }

  validates :name, :country_code, :effective_from, presence: true
  validates :country_code, length: { is: 2 }
  validates :effective_to, comparison: { greater_than_or_equal_to: :effective_from }, allow_nil: true
  validates :pf_employee_rate, :pf_employer_rate, :esic_employee_rate, :esic_employer_rate, :tds_rate,
            numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 100 }
  validates :pf_wage_ceiling_minor, :esic_wage_ceiling_minor, :pt_amount_minor, :pt_threshold_minor,
            numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  scope :effective_on, ->(date) {
    where("effective_from <= ? AND (effective_to IS NULL OR effective_to >= ?)", date, date)
  }

  def self.current_for(organization, date)
    effective_on(date).where(organization: organization).active.order(effective_from: :desc).first
  end
end
