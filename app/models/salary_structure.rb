class SalaryStructure < ApplicationRecord
  belongs_to :employee
  belongs_to :organization
  belongs_to :approved_by, class_name: "Employee", optional: true

  enum :status, { pending: 0, active: 1, inactive: 2 }

  validates :effective_from, :ctc_minor, :basic_minor, :hra_minor, presence: true
  validates :effective_to, comparison: { greater_than_or_equal_to: :effective_from }, allow_nil: true
  validates :ctc_minor, :basic_minor, :hra_minor, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :currency, presence: true
  validate :fixed_components_must_fit_within_ctc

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
end
