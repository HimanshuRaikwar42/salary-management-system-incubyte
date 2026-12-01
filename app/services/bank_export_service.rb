class BankExportService
  HEADERS = [
    "Employee Number",
    "Employee Name",
    "Account Name",
    "Account Number",
    "IFSC",
    "Amount",
    "Currency",
    "Period",
    "Narration",
    "Status"
  ].freeze

  def self.render(batch)
    rows = [ csv_row(HEADERS) ]
    batch.payment_batch_items.includes(:employee, payroll_item: :payroll_run).find_each do |item|
      next unless item.payable? || item.paid?

      rows << csv_row([
        item.employee.employee_number,
        item.employee.name,
        item.account_name,
        item.account_number,
        item.ifsc,
        format("%.2f", item.amount_minor / 100.0),
        batch.currency,
        batch.payroll_run.period,
        "SALARY #{batch.payroll_run.period} #{item.employee.employee_number}",
        item.status
      ])
    end
    rows.join("\n") + "\n"
  end

  def self.csv_row(values)
    values.map { |value| escape(value) }.join(",")
  end

  def self.escape(value)
    text = value.to_s
    text = "'#{text}" if text.match?(/\A[\s]*[=+\-@]/)
    return text unless text.include?(",") || text.include?('"') || text.include?("\n") || text.include?("\r")

    %("#{text.gsub('"', '""')}")
  end
end
