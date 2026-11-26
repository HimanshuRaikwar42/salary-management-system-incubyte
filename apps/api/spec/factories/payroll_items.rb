FactoryBot.define do
  factory :payroll_item do
    association :payroll_run
    employee { association(:employee, organization: payroll_run.organization) }
    status { :calculated }
    period_days { 30 }
    payable_days { 30 }
    lop_days { 0 }
    compoff_days { 0 }
    gross_minor { 10_000 }
    deductions_minor { 2_000 }
    employer_cost_minor { 11_000 }
    net_minor { 8_000 }
    currency { payroll_run.organization.default_currency }
  end
end
