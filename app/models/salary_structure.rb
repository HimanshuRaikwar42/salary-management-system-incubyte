class SalaryStructure < ApplicationRecord
  belongs_to :employee
  belongs_to :organization
  belongs_to :approved_by, class_name: "Employee", optional: true

  enum :status, { pending: 0, active: 1, inactive: 2 }

  validates :effective_from, :ctc_minor, :basic_minor, :hra_minor, presence: true
  validates :effective_to, comparison: { greater_than_or_equal_to: :effective_from }, allow_nil: true
  validates :ctc_minor, numericality: { only_integer: true, greater_than: 0 }
  validates :basic_minor, :hra_minor, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :currency, presence: true, format: { with: /\A[A-Z]{3}\z/ }
  validate :fixed_components_must_fit_within_ctc
  validate :employee_belongs_to_organization
  validate :appraisal_dates_are_ordered
  validate :active_effective_dates_do_not_overlap, if: :active?
  before_validation :normalize_currency

  scope :effective_on, ->(date) {
    where("effective_from <= ? AND (effective_to IS NULL OR effective_to >= ?)", date, date)
  }

  def self.current_for(employee, date)
    effective_on(date).where(employee: employee).active.order(effective_from: :desc).first
  end

  private

  def fixed_components_must_fit_within_ctc
    return if basic_minor.nil? || hra_minor.nil? || ctc_minor.nil?

    errors.add(:ctc_minor, "must cover basic salary and housing allowance") if basic_minor + hra_minor > ctc_minor
  end

  def employee_belongs_to_organization
    return if employee.nil? || employee.organization_id == organization_id

    errors.add(:employee, "must belong to the same organization")
  end

  def appraisal_dates_are_ordered
    return if appraisal_date.nil? || next_appraisal_date.nil? || next_appraisal_date >= appraisal_date

    errors.add(:next_appraisal_date, "must be on or after the appraisal date")
  end

  def active_effective_dates_do_not_overlap
    return if employee_id.nil? || effective_from.nil?

    overlapping = self.class.active.where(employee_id: employee_id)
      .where.not(id: id)
      .where("effective_from <= ?", effective_to || Date.new(9999, 12, 31))
      .where("effective_to IS NULL OR effective_to >= ?", effective_from)

    errors.add(:effective_from, "overlaps another active salary structure") if overlapping.exists?
  end

  def normalize_currency
    self.currency = currency&.upcase
  end
end
