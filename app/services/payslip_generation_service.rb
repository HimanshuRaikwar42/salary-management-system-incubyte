class PayslipGenerationService
  def self.call(payroll_run)
    payroll_run.payroll_items.includes(employee: :salary_profile).find_each do |item|
      next if item.exception?

      Payslip.find_or_create_by!(payroll_item: item) do |payslip|
        payslip.organization = payroll_run.organization
        payslip.employee = item.employee
        payslip.period = payroll_run.period
        payslip.gross_minor = item.gross_minor
        payslip.deductions_minor = item.deductions_minor
        payslip.net_minor = item.net_minor
        payslip.currency = item.currency
        payslip.employee_snapshot = employee_snapshot(item.employee).to_json
        payslip.organization_snapshot = organization_snapshot(payroll_run.organization).to_json
      end
    end
  end

  def self.employee_snapshot(employee)
    {
      employee_number: employee.employee_number,
      first_name: employee.first_name,
      last_name: employee.last_name,
      email: employee.email,
      phone: employee.phone,
      country_code: employee.country_code,
      employment_type: employee.employment_type,
      department: employee.department,
      designation: employee.designation,
      work_location: employee.work_location,
      address_line1: employee.address_line1,
      address_line2: employee.address_line2,
      city: employee.city,
      state: employee.state,
      postal_code: employee.postal_code,
      joining_date: employee.joining_date,
      salary_profile: {
        pf_number: employee.salary_profile&.pf_number,
        esic_number: employee.salary_profile&.esic_number,
        account_name: employee.salary_profile&.account_name,
        bank_name: employee.salary_profile&.bank_name,
        branch_name: employee.salary_profile&.branch_name,
        salary_account: employee.salary_profile&.salary_account,
        account_number_masked: mask_account_number(employee.salary_profile&.encrypted_account_number),
        ifsc: employee.salary_profile&.ifsc
      }.compact
    }
  end

  def self.organization_snapshot(organization)
    {
      name: organization.name,
      legal_name: organization.legal_name,
      country_code: organization.country_code,
      default_currency: organization.default_currency,
      address_line1: organization.address_line1,
      address_line2: organization.address_line2,
      city: organization.city,
      state: organization.state,
      postal_code: organization.postal_code,
      phone: organization.phone,
      email: organization.email,
      website: organization.website
    }.compact
  end

  def self.mask_account_number(value)
    return if value.blank?

    "#{'*' * [ value.length - 4, 0 ].max}#{value.last(4)}"
  end
end
