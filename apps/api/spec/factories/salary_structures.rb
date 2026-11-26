FactoryBot.define do
  factory :salary_structure do
    association :organization
    employee { association(:employee, organization: organization) }
    status { :active }
    effective_from { Date.new(2024, 1, 1) }
    ctc_minor { 6_000_000 }
    currency { organization.default_currency }
    basic_minor { 3_000_000 }
    hra_minor { 1_500_000 }
  end
end
