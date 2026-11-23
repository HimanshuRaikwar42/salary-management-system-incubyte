class PayslipGenerationService
  def self.call(payroll_run)
    payroll_run.payroll_items.includes(:employee).find_each do |item|
      next if item.exception?

      Payslip.find_or_create_by!(payroll_item: item) do |payslip|
        payslip.organization = payroll_run.organization
        payslip.employee = item.employee
        payslip.period = payroll_run.period
        payslip.gross_minor = item.gross_minor
        payslip.deductions_minor = item.deductions_minor
        payslip.net_minor = item.net_minor
        payslip.currency = item.currency
      end
    end
  end
end
