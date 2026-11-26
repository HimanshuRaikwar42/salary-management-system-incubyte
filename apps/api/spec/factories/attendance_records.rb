FactoryBot.define do
  factory :attendance_record do
    association :organization
    employee { association(:employee, organization: organization) }
    period { "2026-11" }
    present_days { 30 }
    lop_days { 0 }
    compoff_days { 0 }
    status { :pending }
    source { "employee_self_service" }
  end
end
