class PayslipPdfService
  PAGE_WIDTH = 612
  PAGE_HEIGHT = 792

  def self.render(payslip)
    new(payslip).render
  end

  def initialize(payslip)
    @payslip = payslip
  end

  def render
    item = @payslip.payroll_item
    employee = @payslip.employee
    organization = @payslip.organization
    trace = parse_trace(item.calculation_trace)
    lines = [
      organization.name.to_s,
      "Payslip",
      "",
      "Employee: #{employee.name}",
      "Employee number: #{employee.employee_number}",
      "Period: #{@payslip.period}",
      "Currency: #{@payslip.currency}",
      "",
      "Earnings",
      "  Basic: #{money(trace['basic_minor'])}",
      "  HRA: #{money(trace['hra_minor'])}",
      "  Gross: #{money(@payslip.gross_minor)}",
      "",
      "Deductions",
      "  Provident fund: #{money(trace['employee_pf_minor'])}",
      "  ESIC: #{money(trace['employee_esic_minor'])}",
      "  Professional tax: #{money(trace['pt_minor'])}",
      "  TDS: #{money(trace['tds_minor'])}",
      "  Total deductions: #{money(@payslip.deductions_minor)}",
      "",
      "Net pay: #{money(@payslip.net_minor)}",
      "Payable days: #{item.payable_days} / #{item.period_days}",
      "LOP days: #{item.lop_days}",
      "Comp-off days: #{item.compoff_days}",
      "",
      "This document is generated from the locked payroll item snapshot.",
      "Checksum: #{@payslip.checksum || 'pending'}"
    ]

    build_pdf(lines)
  end

  private

  def money(value)
    format("%.2f", value.to_i / 100.0)
  end

  def parse_trace(raw)
    return {} if raw.blank?
    JSON.parse(raw)
  rescue JSON::ParserError
    {}
  end

  def build_pdf(lines)
    content_stream = + "BT\n/F1 12 Tf\n50 750 Td\n14 TL\n"
    lines.each_with_index do |line, index|
      content_stream << "T*\n" if index.positive?
      content_stream << "(#{pdf_escape(line)}) Tj\n"
    end
    content_stream << "ET\n"

    objects = []
    objects << "<< /Type /Catalog /Pages 2 0 R >>"
    objects << "<< /Type /Pages /Kids [3 0 R] /Count 1 >>"
    objects << "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 #{PAGE_WIDTH} #{PAGE_HEIGHT}] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>"
    objects << "<< /Length #{content_stream.bytesize} >>\nstream\n#{content_stream}endstream"
    objects << "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>"

    io = + "%PDF-1.4\n"
    offsets = [0]
    objects.each_with_index do |object, index|
      offsets << io.bytesize
      io << "#{index + 1} 0 obj\n#{object}\nendobj\n"
    end
    xref_pos = io.bytesize
    io << "xref\n0 #{objects.length + 1}\n"
    io << "0000000000 65535 f \n"
    offsets[1..].each { |offset| io << format("%010d 00000 n \n", offset) }
    io << "trailer << /Size #{objects.length + 1} /Root 1 0 R >>\nstartxref\n#{xref_pos}\n%%EOF\n"
    io
  end

  def pdf_escape(text)
    text.to_s.encode("ASCII", invalid: :replace, undef: :replace, replace: "?").gsub("\\", "\\\\").gsub("(", "\\(").gsub(")", "\\)")
  end
end
