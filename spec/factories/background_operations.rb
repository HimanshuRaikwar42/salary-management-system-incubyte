FactoryBot.define do
  factory :background_operation do
    association :organization
    operation_type { "prepare_payroll" }
    status { :queued }
  end
end
