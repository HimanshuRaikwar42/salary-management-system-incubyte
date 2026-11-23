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
    employee = snapshot(@payslip.employee_snapshot, PayslipGenerationService.employee_snapshot(@payslip.employee))
    organization = snapshot(@payslip.organization_snapshot, PayslipGenerationService.organization_snapshot(@payslip.organization))
    trace = parse_trace(item.calculation_trace)
    employer_address = [organization["address_line1"], organization["address_line2"], organization["city"], organization["state"], organization["postal_code"], organization["country_code"]].compact_blank.join(", ")
    lines = [
      organization["name"].to_s,
      organization["legal_name"].to_s,
      employer_address,
      "Payslip",
      "",
      "Employee: #{[employee["first_name"], employee["last_name"]].compact_blank.join(" ")}",
      "Employee number: #{employee["employee_number"]}",
      "Department / designation: #{[employee["department"], employee["designation"]].compact_blank.join(" / ")}",
      "Employee country: #{employee["country_code"]}",
      "Employee email: #{employee["email"]}",
      "Employee phone: #{employee["phone"]}",
      "Work location: #{employee["work_location"]}",
      "Home address: #{[employee["address_line1"], employee["address_line2"], employee["city"], employee["state"], employee["postal_code"]].compact_blank.join(", ")}",
      "Tax IDs: PF #{employee.dig("salary_profile", "pf_number")} · ESIC #{employee.dig("salary_profile", "esic_number")}",
      "Period: #{@payslip.period}",
      "Currency: #{@payslip.currency}",
      "Payable days: #{item.payable_days} / #{item.period_days}",
      "LOP days: #{item.lop_days} · Comp-off days: #{item.compoff_days}",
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
      "Employer contributions",
      "  Provident fund: #{money(trace['employer_pf_minor'])}",
      "  ESIC: #{money(trace['employer_esic_minor'])}",
      "",
      "Net pay: #{money(@payslip.net_minor)}",
      "Statutory policy ID: #{trace['statutory_policy_id'] || 'Not recorded'}",
      "Bank: #{employee.dig("salary_profile", "bank_name")} · Account: #{employee.dig("salary_profile", "account_number_masked")} · IFSC: #{employee.dig("salary_profile", "ifsc")}",
      "Organization contact: #{[organization["phone"], organization["email"], organization["website"]].compact_blank.join(" · ")}",
      "",
      "This document is generated from the locked payroll item snapshot.",
      "Checksum: #{@payslip.checksum || 'pending'}"
    ].reject(&:blank?)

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

  def snapshot(raw, fallback)
    return fallback if raw.blank?

    JSON.parse(raw)
  rescue JSON::ParserError
    fallback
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
