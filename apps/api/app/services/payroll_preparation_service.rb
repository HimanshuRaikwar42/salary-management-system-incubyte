class PayrollPreparationService
  def self.call(payroll_run)
    new(payroll_run).call
  end

  def initialize(payroll_run)
    @payroll_run = payroll_run
  end

  def call
    period_date = Date.strptime(@payroll_run.period, "%Y-%m")
    period_days = Time.days_in_month(period_date.month, period_date.year)

    @payroll_run.organization.employees.active.find_each do |employee|
      structure = SalaryStructure.current_for(employee, period_date)
      if structure.nil?
        PayrollItem.create!(payroll_run: @payroll_run, employee: employee, status: :exception, period_days: period_days, payable_days: 0, lop_days: 0, compoff_days: 0, gross_minor: 0, deductions_minor: 0, employer_cost_minor: 0, net_minor: 0, currency: @payroll_run.organization.default_currency || "USD", calculation_trace: { exception: "No effective salary structure" }.to_json)
        next
      end

      payable_days = period_days
      basic = Money::Calculator.prorate(structure.basic_minor.to_i, payable_days, period_days)
      hra = Money::Calculator.prorate(structure.hra_minor.to_i, payable_days, period_days)
      gross = basic + hra
      employee_pf = Money::Calculator.percentage([basic, 15_000_00].min, 12)
      deductions = employee_pf

      PayrollItem.create!(payroll_run: @payroll_run, employee: employee, salary_structure: structure, status: :calculated, period_days: period_days, payable_days: payable_days, lop_days: 0, compoff_days: 0, gross_minor: gross, deductions_minor: deductions, employer_cost_minor: gross + employee_pf, net_minor: gross - deductions, currency: structure.currency, calculation_trace: { basic_minor: basic, hra_minor: hra, employee_pf_minor: employee_pf }.to_json)
    end
  end
end
