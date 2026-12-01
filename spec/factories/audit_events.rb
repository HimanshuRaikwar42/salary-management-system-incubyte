FactoryBot.define do
  factory :audit_event do
    association :organization
    sequence(:action) { |number| "test.action#{number}" }
  end
end
