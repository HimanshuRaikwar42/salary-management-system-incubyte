FactoryBot.define do
  factory :salary_profile do
    association :employee
    status { :onboarding }
    pf_applicable { false }
    esic_applicable { false }
  end
end
