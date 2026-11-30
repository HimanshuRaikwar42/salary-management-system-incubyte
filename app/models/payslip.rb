class Payslip < ApplicationRecord
  PDF_RENDERER_VERSION = 1

  belongs_to :organization
  belongs_to :payroll_item
  belongs_to :employee

  validates :period, presence: true, format: { with: /\A\d{4}-(0[1-9]|1[0-2])\z/ }
  validates :payroll_item_id, uniqueness: true

  def ensure_pdf!
    with_lock do
      return self if pdf_data.present? && pdf_renderer_version == PDF_RENDERER_VERSION

      pdf = PayslipPdfService.render(self)
      update!(
        pdf_data: pdf,
        checksum: Digest::SHA256.hexdigest(pdf),
        generated_at: Time.current,
        pdf_renderer_version: PDF_RENDERER_VERSION
      )
    end
    self
  end
end
