organization = Organization.find_or_create_by!(name: "ACME Global") do |record|
  record.legal_name = "ACME Corporation"
  record.country_code = "US"
  record.default_currency = "USD"
  record.timezone = "UTC"
  record.status = :active
end

100.times do |index|
  employee = Employee.find_or_create_by!(employee_number: format("EMP-%05d", index + 1), organization: organization) do |record|
    record.first_name = "Employee"
    record.last_name = format("%05d", index + 1)
    record.email = "emp-%05d@example.com" % (index + 1)
    record.employment_status = :active
    record.joining_date = Date.new(2024, 1, 1) + (index % 730)
  end
  SalaryProfile.find_or_create_by!(employee: employee) do |profile|
    profile.status = :verified
    profile.pf_applicable = index.even?
    profile.esic_applicable = false
    profile.salary_account = true
  end
  SalaryStructure.find_or_create_by!(employee: employee, effective_from: Date.new(2024, 1, 1)) do |structure|
    structure.organization = organization
    structure.status = :active
    structure.ctc_minor = 60_000_00
    structure.currency = "USD"
    structure.basic_minor = 30_000_00
    structure.hra_minor = 15_000_00
  end
end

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
