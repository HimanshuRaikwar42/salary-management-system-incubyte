require "prawn"
require "prawn/table"

class PayslipPdfService
  NAVY = "1F2E57"
  BLUE = "5866C1"
  PALE_BLUE = "F0F2FC"
  TEXT = "292F3D"
  MUTED = "6B7280"
  RULE = "D1D5DB"

  def self.render(payslip)
    new(payslip).render
  end

  def initialize(payslip)
    @payslip = payslip
    @item = payslip.payroll_item
    @employee = snapshot(payslip.employee_snapshot, PayslipGenerationService.employee_snapshot(payslip.employee))
    @organization = snapshot(payslip.organization_snapshot, PayslipGenerationService.organization_snapshot(payslip.organization))
    @trace = parse_trace(@item.calculation_trace)
    @salary_profile = @employee["salary_profile"] || {}
  end

  def render
    pdf = Prawn::Document.new(page_size: "A4", margin: [ 34, 42, 38, 42 ], compress: false)
    font_path = Rails.root.join("app/assets/fonts/DejaVuSans.ttf")
    bold_font_path = Rails.root.join("app/assets/fonts/DejaVuSans-Bold.ttf")
    pdf.font_families.update(
      "UnicodeSans" => {
        normal: font_path.to_s,
        bold: bold_font_path.to_s
      }
    )
    pdf.font("UnicodeSans")
    draw_header(pdf)
    draw_employee_details(pdf)
    draw_payroll_tables(pdf)
    draw_net_pay(pdf)
    draw_payment_details(pdf)
    draw_authorization(pdf)
    pdf.render
  end

  private

  def draw_header(pdf)
    width = pdf.bounds.width
    top = pdf.cursor
    pdf.fill_color(PALE_BLUE)
    pdf.fill_rectangle([ 0, top ], 58, 58)
    pdf.stroke_color(BLUE)
    pdf.line_width(1.2)
    pdf.stroke_rectangle([ 0, top ], 58, 58)
    initials = @organization["name"].to_s.split.filter_map { |part| part[0] }.first(2).join.upcase
    pdf.fill_color(BLUE)
    pdf.draw_text(initials.presence || "CO", at: [ 10, top - 35 ], size: 20, style: :bold)

    pdf.bounding_box([ 70, top ], width: width - 70, height: 66) do
      pdf.fill_color(NAVY)
      pdf.text fit(@organization["name"], 40), size: 18, style: :bold, align: :right
      pdf.fill_color(MUTED)
      pdf.text fit(@organization["legal_name"], 65), size: 8, align: :right if @organization["legal_name"].present?
      address = organization_address
      pdf.text fit(address, 75), size: 7, align: :right if address.present?
      pdf.move_down(2)
      pdf.fill_color(BLUE)
      pdf.text "PAYSLIP", size: 17, style: :bold, align: :right
    end
    pdf.move_down(10)
    pdf.stroke_color(RULE)
    pdf.stroke_horizontal_rule
    pdf.move_down(13)
  end

  def draw_employee_details(pdf)
    details = [
      [ "Month", period_label ],
      [ "Employee Name", employee_name ],
      [ "Employee ID", @employee["employee_number"] ],
      [ "Department", @employee["department"] ],
      [ "Designation", @employee["designation"] ],
      [ pay_date_label, pay_date.strftime("%d %b %Y") ]
    ]
    rows = details.map do |label, value|
      [
        { content: label, font_style: :bold, text_color: MUTED },
        { content: ": #{display(value)}", text_color: TEXT }
      ]
    end
    pdf.table(rows, column_widths: [ 100, 250 ], cell_style: { size: 8, padding: [ 2, 3 ], borders: [] }) do |table|
      table.columns(0).font_style = :bold
    end

    pdf.bounding_box([ pdf.bounds.width - 92, pdf.cursor + 91 ], width: 92, height: 87) do
      pdf.fill_color(MUTED)
      pdf.text "COUNTRY", size: 7, style: :bold, align: :right
      pdf.fill_color(NAVY)
      pdf.text display(@employee["country_code"]), size: 9, style: :bold, align: :right
      pdf.move_down(4)
      pdf.fill_color(MUTED)
      pdf.text "CURRENCY", size: 7, style: :bold, align: :right
      pdf.fill_color(NAVY)
      pdf.text @payslip.currency, size: 9, style: :bold, align: :right
      pdf.move_down(4)
      pdf.fill_color(MUTED)
      pdf.text "PAYABLE DAYS", size: 7, style: :bold, align: :right
      pdf.fill_color(NAVY)
      pdf.text "#{decimal(@item.payable_days)} / #{@item.period_days}", size: 9, style: :bold, align: :right
    end

    pdf.move_down(4)
    pdf.fill_color(MUTED)
    pdf.text "LOSS OF PAY: #{decimal(@item.lop_days)} days    COMP-OFF: #{decimal(@item.compoff_days)} days", size: 7
    pdf.move_down(11)
  end

  def draw_payroll_tables(pdf)
    earnings = [
      [ "Basic Salary", @trace["basic_minor"] ],
      [ "Housing Allowance", @trace["hra_minor"] ]
    ]
    draw_table(pdf, "EARNINGS", earnings, "Total Earnings", @payslip.gross_minor)
    deductions = [
      [ "Provident Fund", @trace["employee_pf_minor"] ],
      [ "Employee ESIC", @trace["employee_esic_minor"] ],
      [ "Professional Tax", @trace["pt_minor"] ],
      [ "Income Tax (TDS)", @trace["tds_minor"] ]
    ]
    draw_table(pdf, "DEDUCTIONS", deductions, "Total Deductions", @payslip.deductions_minor)

    contributions = [
      [ "Employer Provident Fund", @trace["employer_pf_minor"] ],
      [ "Employer ESIC", @trace["employer_esic_minor"] ]
    ].reject { |_label, amount| amount.to_i.zero? }
    return if contributions.empty?

    pdf.move_down(8)
    pdf.fill_color(BLUE)
    pdf.text "EMPLOYER CONTRIBUTIONS", size: 8, style: :bold
    pdf.move_down(3)
    pdf.table(
      [ [ "Description", "Amount (#{@payslip.currency})" ], *contributions.map { |label, amount| [ label, format_money(amount) ] } ],
      column_widths: [ pdf.bounds.width - 150, 150 ],
      cell_style: { size: 8, padding: [ 5, 6 ], borders: [ :bottom ], border_color: RULE }
    ) do |table|
      table.row(0).background_color = BLUE
      table.row(0).text_color = "FFFFFF"
      table.row(0).font_style = :bold
      table.row(0).borders = []
      table.column(1).align = :right
    end
  end

  def draw_table(pdf, title, rows, total_label, total_minor)
    pdf.fill_color(NAVY)
    pdf.text title, size: 9, style: :bold
    pdf.move_down(4)
    data = [
      [ "Description", "Amount (#{@payslip.currency})" ],
      *rows.map { |label, amount| [ label, format_money(amount) ] },
      [ total_label, format_money(total_minor) ]
    ]
    pdf.table(data, column_widths: [ pdf.bounds.width - 150, 150 ], cell_style: { size: 8, padding: [ 5, 6 ] }) do |table|
      table.row(0).background_color = BLUE
      table.row(0).text_color = "FFFFFF"
      table.row(0).font_style = :bold
      table.row(0).borders = []
      table.row(-1).font_style = :bold
      table.row(-1).text_color = NAVY
      table.row(-1).borders = [ :top ]
      table.row(-1).border_color = BLUE
      table.column(1).align = :right
      table.rows(1..-2).borders = [ :bottom ]
      table.rows(1..-2).border_color = RULE
    end
    pdf.move_down(8)
  end

  def draw_net_pay(pdf)
    pdf.move_down(1)
    pdf.fill_color(NAVY)
    pdf.fill_rounded_rectangle([ 0, pdf.cursor ], pdf.bounds.width, 43, 4)
    pdf.fill_color("FFFFFF")
    pdf.draw_text("NET PAY", at: [ 12, pdf.cursor - 17 ], size: 9, style: :bold)
    pdf.draw_text("Take-home amount for #{period_label}", at: [ 12, pdf.cursor - 31 ], size: 7)
    pdf.text_box(
      format_money(@payslip.net_minor),
      at: [ pdf.bounds.width - 150, pdf.cursor - 10 ],
      width: 138,
      height: 24,
      size: 15,
      style: :bold,
      align: :right
    )
    pdf.move_down(55)
  end

  def draw_payment_details(pdf)
    rows = [
      [ "Bank Account", @salary_profile["account_number_masked"].presence || "Not provided" ],
      [ "Bank / Branch", [ @salary_profile["bank_name"], @salary_profile["branch_name"] ].compact_blank.join(" / ") ],
      [ "Payment Mode", @salary_profile["salary_account"] ? "Bank Transfer" : "Not configured" ],
      [ "IFSC / Routing", @salary_profile["ifsc"] ],
      [ "PF / ESIC IDs", [ "PF #{@salary_profile["pf_number"]}", "ESIC #{@salary_profile["esic_number"]}" ].reject { |value| value.end_with?(" ") }.join("  |  ") ]
    ]
    pdf.fill_color(NAVY)
    pdf.text "PAYMENT DETAILS", size: 8, style: :bold
    pdf.move_down(4)
    pdf.table(rows.map { |label, value| [ { content: label, font_style: :bold, text_color: MUTED }, ": #{display(value)}" ] },
              column_widths: [ 100, pdf.bounds.width - 100 ],
              cell_style: { size: 7, padding: [ 2, 3 ], borders: [] })
  end

  def draw_authorization(pdf)
    pdf.move_down(28)
    pdf.bounding_box([ pdf.bounds.width - 190, pdf.cursor ], width: 190, height: 52) do
      pdf.fill_color(MUTED)
      pdf.text "AUTHORIZED BY", size: 7, style: :bold, align: :right
      pdf.fill_color(NAVY)
      pdf.text display(@item.payroll_run.approved_by&.name.presence || "Approved payroll run"), size: 8, style: :bold, align: :right
      pdf.fill_color(MUTED)
      pdf.text "Authorized electronically", size: 7, align: :right
      pdf.move_down(3)
      pdf.stroke_color(RULE)
      pdf.stroke_horizontal_rule
    end

    pdf.move_down(5)
    pdf.stroke_color(RULE)
    pdf.stroke_horizontal_rule
    pdf.move_down(5)
    pdf.fill_color(MUTED)
    pdf.text fit(organization_contact, 120), size: 6 if organization_contact.present?
    pdf.text "Generated from the locked payroll record.", size: 6
  end

  def period_label
    Date.strptime(@payslip.period, "%Y-%m").strftime("%B %Y")
  end

  def pay_date
    paid_batch = @item.payroll_run.payment_batches.find(&:paid?)
    paid_batch&.paid_at&.to_date || Date.strptime(@payslip.period, "%Y-%m").end_of_month
  end

  def pay_date_label
    @item.payroll_run.payment_batches.any?(&:paid?) ? "Pay Date" : "Scheduled Pay Date"
  end

  def organization_address
    [ @organization["address_line1"], @organization["address_line2"], @organization["city"], @organization["state"], @organization["postal_code"] ].compact_blank.join(", ")
  end

  def organization_contact
    [ @organization["phone"], @organization["email"], @organization["website"] ].compact_blank.join("  |  ")
  end

  def employee_name
    [ @employee["first_name"], @employee["last_name"] ].compact_blank.join(" ")
  end

  def decimal(value)
    number = value.to_d
    number.frac.zero? ? number.to_i.to_s : number.to_s("F")
  end

  def format_money(value)
    minor_units = value.to_i
    whole_units = minor_units.abs / 100
    cents = minor_units.abs % 100
    grouped_units = whole_units.to_s.reverse.scan(/.{1,3}/).join(",").reverse
    amount = "#{minor_units.negative? ? "-" : ""}#{grouped_units}.#{format("%02d", cents)}"
    "#{@payslip.currency} #{amount}"
  end

  def fit(value, max_length)
    text = value.to_s.squish
    return text if text.length <= max_length

    "#{text.first(max_length - 3)}..."
  end

  def display(value)
    I18n.transliterate(value.to_s).presence || "-"
  end

  def parse_trace(raw)
    raw.blank? ? {} : JSON.parse(raw)
  rescue JSON::ParserError
    {}
  end

  def snapshot(raw, fallback)
    (raw.blank? ? fallback : JSON.parse(raw)).deep_stringify_keys
  rescue JSON::ParserError
    fallback.deep_stringify_keys
  end
end
