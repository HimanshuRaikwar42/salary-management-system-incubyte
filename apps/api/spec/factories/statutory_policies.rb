FactoryBot.define do
  factory :statutory_policy do
    association :organization
    sequence(:name) { |number| "Statutory policy #{number}" }
    country_code { organization.country_code }
    effective_from { Date.new(2024, 1, 1) }
    status { :active }
    pf_enabled { true }
    pf_employee_rate { 12 }
    pf_employer_rate { 12 }
    pf_wage_ceiling_minor { 15_000_00 }
    esic_enabled { false }
    pt_enabled { false }
    tds_enabled { false }
  end
end
