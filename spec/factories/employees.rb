FactoryBot.define do
  factory :employee do
    association :organization
    sequence(:employee_number) { |number| format("EMP-%05d", number) }
    first_name { "Taylor" }
    last_name { "Employee" }
    sequence(:email) { |number| "employee-#{number}@example.com" }
    country_code { organization.country_code }
    employment_status { :active }
  end
end
