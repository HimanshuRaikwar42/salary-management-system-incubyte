class Payslip < ApplicationRecord
  belongs_to :organization
  belongs_to :payroll_item
  belongs_to :employee

  validates :period, presence: true
  validates :payroll_item_id, uniqueness: true

  def ensure_pdf!
    return self if pdf_data.present?

    pdf = PayslipPdfService.render(self)
    update!(pdf_data: pdf, checksum: Digest::SHA256.hexdigest(pdf), generated_at: Time.current)
    self
  end
end
