FactoryBot.define do
  factory :attendance_import do
    association :organization
    period { "2026-11" }
    source { "manual_csv" }
    status { :received }
  end
end
