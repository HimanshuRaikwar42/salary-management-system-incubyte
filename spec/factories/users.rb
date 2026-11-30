FactoryBot.define do
  factory :user do
    association :organization
    sequence(:email) { |number| "user-#{number}@example.com" }
    password { "Password123!" }
    password_confirmation { password }
    role { :hr }
    active { true }

    trait :super_admin do
      organization { nil }
      role { :super_admin }
    end

    trait :admin do
      role { :admin }
    end
  end
end
