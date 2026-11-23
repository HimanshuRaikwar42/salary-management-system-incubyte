Organization.delete_all

organization = Organization.create!(
  name: "ACME Global",
  legal_name: "ACME Corporation",
  country_code: "US",
  default_currency: "USD",
  timezone: "UTC",
  status: :active
)

10_000.times do |index|
  number = format("EMP-%05d", index + 1)
  employee = Employee.create!(
    organization: organization,
    employee_number: number,
    first_name: "Employee",
    last_name: format("%05d", index + 1),
    email: "#{number.downcase}@example.com",
    employment_status: :active,
    joining_date: Date.new(2024, 1, 1) + (index % 730),
    confirmation_date: Date.new(2024, 4, 1) + (index % 730)
  )

  SalaryProfile.create!(
    employee: employee,
    status: :verified,
    pf_applicable: index.even?,
    esic_applicable: false,
    salary_account: true,
    account_name: employee.name,
    encrypted_account_number: format("111100%08d", index + 1),
    ifsc: "HDFC0001234",
    bank_name: "HDFC Bank"
  ) unless employee.salary_profile

  SalaryStructure.create!(
    employee: employee,
    organization: organization,
    status: :active,
    effective_from: Date.new(2024, 1, 1),
    ctc_minor: 60_000_00 + (index % 100) * 100_00,
    currency: "USD",
    basic_minor: 30_000_00 + (index % 100) * 50_00,
    hra_minor: 15_000_00 + (index % 100) * 25_00,
    notice_period: 30,
    service_agreement: false,
    appraisal_date: Date.new(2025, 1, 1),
    next_appraisal_date: Date.new(2026, 1, 1)
  )
end

StatutoryPolicy.find_or_create_by!(organization: organization, name: "Default PF policy") do |policy|
  policy.country_code = organization.country_code.presence || "US"
  policy.effective_from = Date.new(2024, 1, 1)
  policy.status = :active
  policy.pf_enabled = true
  policy.pf_employee_rate = 12
  policy.pf_employer_rate = 12
  policy.pf_wage_ceiling_minor = 15_000_00
end

puts "Seeded #{Organization.count} organization and #{Employee.count} employees"

User.find_or_create_by!(email: "superadmin@example.com") do |user|
  user.password = "Password123!"
  user.password_confirmation = "Password123!"
  user.role = :super_admin
  user.active = true
end

User.find_or_create_by!(email: "admin@example.com") do |user|
  user.organization = organization
  user.password = "Password123!"
  user.password_confirmation = "Password123!"
  user.role = :admin
  user.active = true
end

User.find_or_create_by!(email: "hr@example.com") do |user|
  user.organization = organization
  user.password = "Password123!"
  user.password_confirmation = "Password123!"
  user.role = :hr
  user.active = true
end
