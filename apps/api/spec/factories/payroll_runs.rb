FactoryBot.define do
  factory :payroll_run do
    association :organization
    period { "2026-11" }
    run_type { :regular }
  end
end
