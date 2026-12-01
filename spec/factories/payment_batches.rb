FactoryBot.define do
  factory :payment_batch do
    association :organization
    payroll_run { association(:payroll_run, organization: organization) }
    status { :draft }
    bank_format { "neft_csv" }
    currency { organization.default_currency }
  end

  factory :payment_batch_item do
    association :payment_batch
    payroll_item { association(:payroll_item, payroll_run: payment_batch.payroll_run) }
    employee { payroll_item.employee }
    amount_minor { payroll_item.net_minor }
    status { :payable }
  end
end
