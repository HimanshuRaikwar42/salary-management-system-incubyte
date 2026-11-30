class StatutoryPolicy < ApplicationRecord
  belongs_to :organization

  enum :status, { draft: 0, active: 1, archived: 2 }

  validates :name, :country_code, :effective_from, presence: true
  validates :country_code, format: { with: /\A[A-Z]{2}\z/ }
  validates :effective_to, comparison: { greater_than_or_equal_to: :effective_from }, allow_nil: true
  validates :pf_employee_rate, :pf_employer_rate, :esic_employee_rate, :esic_employer_rate, :tds_rate,
            numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 100 }
  validates :pf_wage_ceiling_minor, :esic_wage_ceiling_minor, :pt_amount_minor, :pt_threshold_minor,
            numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validate :active_effective_dates_do_not_overlap, if: :active?
  before_validation :normalize_country_code

  scope :effective_on, ->(date, country_code = nil) {
    where("effective_from <= ? AND (effective_to IS NULL OR effective_to >= ?)", date, date)
      .then { |scope| country_code.present? ? scope.where(country_code: country_code.upcase) : scope }
  }

  def self.current_for(organization, date, country_code = organization.country_code)
    return if country_code.blank?

    effective_on(date, country_code).where(organization: organization).active.order(effective_from: :desc).first
  end

  private

  def normalize_country_code
    self.country_code = country_code&.upcase
  end

  def active_effective_dates_do_not_overlap
    overlapping = self.class.where(
      organization_id: organization_id,
      country_code: country_code,
      status: self.class.statuses.fetch("active")
    ).where.not(id: id)
      .where("effective_from <= ?", effective_to || Date.new(9999, 12, 31))
      .where("effective_to IS NULL OR effective_to >= ?", effective_from)

    errors.add(:effective_from, "overlaps another active policy for this country") if overlapping.exists?
  end
end
