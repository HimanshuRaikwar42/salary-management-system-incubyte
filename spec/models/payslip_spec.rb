require "rails_helper"

RSpec.describe Payslip, type: :model do
  it { is_expected.to belong_to(:organization) }
  it { is_expected.to belong_to(:payroll_item) }
  it { is_expected.to belong_to(:employee) }
  it { is_expected.to validate_presence_of(:period) }

  it "rejects invalid periods" do
    expect(build(:payslip, period: "2026-13")).not_to be_valid
  end

  it "enforces one payslip per payroll item" do
    payroll_item = create(:payroll_item)
    create(
      :payslip,
      payroll_item: payroll_item,
      organization: payroll_item.payroll_run.organization,
      employee: payroll_item.employee
    )

    duplicate = build(
      :payslip,
      payroll_item: payroll_item,
      organization: payroll_item.payroll_run.organization,
      employee: payroll_item.employee
    )

    expect(duplicate).not_to be_valid
  end

  it "generates and reuses a PDF at the current renderer version" do
    payslip = create(:payslip)

    first_pdf = payslip.ensure_pdf!.pdf_data
    second_pdf = payslip.ensure_pdf!.pdf_data

    expect(first_pdf).to be_present
    expect(second_pdf).to eq(first_pdf)
    expect(payslip.pdf_renderer_version).to eq(Payslip::PDF_RENDERER_VERSION)
    expect(payslip.checksum).to eq(Digest::SHA256.hexdigest(first_pdf))
  end
end
