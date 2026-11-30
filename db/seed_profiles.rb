module SeedProfiles
  PROFILES = {
    "small" => 1_000,
    "medium" => 5_000,
    "large" => 10_000
  }.freeze

  DEFAULT_PROFILE = "large"

  class << self
    def call(profile: DEFAULT_PROFILE)
      profile = profile.to_s.downcase
      count = PROFILES.fetch(profile) do
        raise ArgumentError, "Unknown seed profile #{profile.inspect}. Use: small, medium, or large"
      end

      puts "Seeding #{profile} profile (#{count.to_s.reverse.scan(/\d{1,3}/).join(',').reverse} employees)..."
      users = nil
      Organization.transaction do
        reset_acme_demo_data!
        organization = create_organization
        users = create_demo_users(organization)
        seed_employees(organization, count)
        seed_statutory_policy(organization)
      end

      puts "Seed complete: #{count} employees, 3 demo users, 1 statutory policy"
      puts "Demo logins: superadmin@example.com, admin@example.com, hr@example.com (Password123!)"
      users
    end

    private

    def reset_acme_demo_data!
      organization = Organization.find_by(name: "ACME Global")
      return unless organization

      employee_ids = organization.employees.ids

      Payslip.where(organization: organization).delete_all
      payment_batch_ids = PaymentBatch.where(organization: organization).ids
      PaymentBatchItem.where(payment_batch_id: payment_batch_ids).delete_all
      PaymentBatch.where(organization: organization).delete_all
      PayrollItem.where(payroll_run_id: organization.payroll_runs.ids).delete_all
      PayrollRun.where(organization: organization).delete_all
      BackgroundOperation.where(organization: organization).delete_all
      AuditEvent.where(organization: organization).delete_all
      AttendanceRecord.where(organization: organization).delete_all
      AttendanceImport.where(organization: organization).delete_all
      SalaryProfile.where(employee_id: employee_ids).delete_all
      SalaryStructure.where(organization: organization).delete_all
      User.where(organization: organization).delete_all
      Employee.where(organization: organization).delete_all
      StatutoryPolicy.where(organization: organization).delete_all
      organization.delete
    end

    def create_organization
      Organization.create!(
        name: "ACME Global",
        legal_name: "ACME Corporation",
        country_code: "US",
        default_currency: "USD",
        timezone: "UTC",
        status: :active
      )
    end

    def create_demo_users(organization)
      super_admin = User.find_or_initialize_by(email: "superadmin@example.com")
      super_admin.assign_attributes(password: "Password123!", password_confirmation: "Password123!", role: :super_admin, active: true, organization: nil)
      super_admin.save!

      admin = User.find_or_initialize_by(email: "admin@example.com")
      admin.assign_attributes(password: "Password123!", password_confirmation: "Password123!", role: :admin, active: true, organization: organization)
      admin.save!

      hr = User.find_or_initialize_by(email: "hr@example.com")
      hr.assign_attributes(password: "Password123!", password_confirmation: "Password123!", role: :hr, active: true, organization: organization)
      hr.save!

      [ super_admin, admin, hr ]
    end

    def seed_employees(organization, count)
      now = Time.current

      count.times.each_slice(500) do |indexes|
        employee_rows = indexes.map do |index|
          number = format("EMP-%05d", index + 1)
          {
            organization_id: organization.id,
            employee_number: number,
            first_name: "Employee",
            last_name: format("%05d", index + 1),
            email: "#{number.downcase}@example.com",
            employment_status: Employee.employment_statuses.fetch("active"),
            joining_date: Date.new(2024, 1, 1) + (index % 730),
            confirmation_date: Date.new(2024, 4, 1) + (index % 730),
            country_code: "US",
            department: %w[Engineering Finance Operations People Sales][index % 5],
            designation: %w[Analyst Associate Specialist Manager Lead][index % 5],
            employment_type: index.even? ? "full_time" : "contract",
            work_location: %w[New\ York Austin Seattle Chicago Remote][index % 5],
            created_at: now,
            updated_at: now
          }
        end

        Employee.insert_all!(employee_rows)
      end

      organization.employees.find_each.with_index do |employee, index|
        SalaryProfile.create!(
          employee: employee,
          status: :verified,
          pf_applicable: index.even?,
          esic_applicable: false,
          salary_account: true,
          account_name: employee.name,
          encrypted_account_number: format("111100%08d", index + 1),
          ifsc: "HDFC0001234",
          bank_name: "HDFC Bank",
          branch_name: "Main Branch"
        )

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
    end

    def seed_statutory_policy(organization)
      StatutoryPolicy.create!(
        organization: organization,
        name: "US FY 2026",
        country_code: "US",
        effective_from: Date.new(2024, 1, 1),
        status: :active,
        pf_enabled: true,
        pf_employee_rate: 12,
        pf_employer_rate: 12,
        pf_wage_ceiling_minor: 15_000_00
      )
    end
  end
end
