FactoryBot.define do
  factory :organization do
    sequence(:name) { |number| "Organization #{number}" }
    country_code { "US" }
    default_currency { "USD" }
    status { :active }
  end
end
