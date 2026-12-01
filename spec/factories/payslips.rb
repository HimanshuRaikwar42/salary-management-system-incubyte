FactoryBot.define do
  factory :payslip do
    association :organization
    sequence(:period) { |number| "2026-%02d" % ((number % 12) + 1) }
    payroll_item do
      association(
        :payroll_item,
        payroll_run: association(:payroll_run, organization: organization, period: period)
      )
    end
    employee { payroll_item.employee }
    gross_minor { payroll_item.gross_minor }
    deductions_minor { payroll_item.deductions_minor }
    net_minor { payroll_item.net_minor }
    currency { organization.default_currency }
  end
end
