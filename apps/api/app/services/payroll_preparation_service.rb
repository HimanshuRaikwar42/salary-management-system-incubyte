class PayrollPreparationService
  def self.call(payroll_run)
    new(payroll_run).call
  end

  def initialize(payroll_run)
    @payroll_run = payroll_run
  end

  def call
    @payroll_run.with_lock do
      raise DomainError, "Only draft or exception payroll can be recalculated" unless @payroll_run.draft? || @payroll_run.exceptions?

      PayrollItem.transaction do
        @payroll_run.payroll_items.destroy_all
        @payroll_run.association(:payroll_items).reset
        @payroll_run.update!(status: :draft)
        period_date = Date.strptime(@payroll_run.period, "%Y-%m")
        period_days = Time.days_in_month(period_date.month, period_date.year)
        employees = @payroll_run.organization.employees.active.includes(:salary_profile).to_a
        employee_ids = employees.map(&:id)
        structures = SalaryStructure.active.effective_on(period_date)
                                   .where(organization_id: @payroll_run.organization_id, employee_id: employee_ids)
                                   .order(effective_from: :desc, id: :desc)
                                   .each_with_object({}) { |structure, indexed| indexed[structure.employee_id] ||= structure }
        attendance_records = AttendanceRecord.where(employee_id: employee_ids, period: @payroll_run.period).index_by(&:employee_id)
        policies_by_country = StatutoryPolicy.active.effective_on(period_date)
          .where(organization_id: @payroll_run.organization_id)
          .order(effective_from: :desc, id: :desc)
          .each_with_object({}) { |policy, indexed| indexed[policy.country_code] ||= policy }

        employees.each do |employee|
          structure = structures[employee.id]
          if structure.nil?
            PayrollItem.create!(
              payroll_run: @payroll_run,
              employee: employee,
              status: :exception,
              period_days: period_days,
              payable_days: 0,
              lop_days: 0,
              compoff_days: 0,
              gross_minor: 0,
              deductions_minor: 0,
              employer_cost_minor: 0,
              net_minor: 0,
              currency: @payroll_run.organization.default_currency || "USD",
              calculation_trace: { exception: "No effective salary structure" }.to_json
            )
            next
          end

          country_code = employee.country_code.presence || @payroll_run.organization.country_code
          statutory_policy = policies_by_country[country_code]
          if statutory_policy.nil?
            PayrollItem.create!(
              payroll_run: @payroll_run,
              employee: employee,
              salary_structure: structure,
              status: :exception,
              period_days: period_days,
              payable_days: 0,
              lop_days: 0,
              compoff_days: 0,
              gross_minor: 0,
              deductions_minor: 0,
              employer_cost_minor: 0,
              net_minor: 0,
              currency: structure.currency,
              calculation_trace: { exception: "No active statutory policy for country #{country_code}" }.to_json
            )
            next
          end

          attendance_record = attendance_records[employee.id]
          if attendance_record && !attendance_record.approved?
            reason = attendance_record.pending? ? "Attendance is awaiting HR approval" : "Attendance was rejected and must be resubmitted"
            PayrollItem.create!(
              payroll_run: @payroll_run,
              employee: employee,
              salary_structure: structure,
              status: :exception,
              period_days: period_days,
              payable_days: 0,
              lop_days: attendance_record.lop_days,
              compoff_days: attendance_record.compoff_days,
              gross_minor: 0,
              deductions_minor: 0,
              employer_cost_minor: 0,
              net_minor: 0,
              currency: structure.currency,
              calculation_trace: {
                exception: reason,
                attendance_status: attendance_record.status,
                employee_country_code: country_code,
                statutory_policy_id: statutory_policy.id
              }.to_json
            )
            next
          end

          attendance = Attendance::Resolver.call(
            employee: employee,
            period: @payroll_run.period,
            period_days: period_days,
            attendance_record: attendance_record
          )
          payable_days = attendance.payable_days
          basic = Money::Calculator.prorate(structure.basic_minor.to_i, payable_days, period_days)
          hra = Money::Calculator.prorate(structure.hra_minor.to_i, payable_days, period_days)
          gross = basic + hra
          statutory = StatutoryPolicyResolver.call(
            organization: @payroll_run.organization,
            employee: employee,
            basic_minor: basic,
            gross_minor: gross,
            period_date: period_date,
            policy: statutory_policy
          )
          deductions = statutory.employee_deductions_minor
          employer_cost = gross + statutory.employer_cost_extra_minor

          PayrollItem.create!(
            payroll_run: @payroll_run,
            employee: employee,
            salary_structure: structure,
            status: :calculated,
            period_days: period_days,
            payable_days: payable_days,
            lop_days: attendance.lop_days,
            compoff_days: attendance.compoff_days,
            gross_minor: gross,
            deductions_minor: deductions,
            employer_cost_minor: employer_cost,
            net_minor: gross - deductions,
            currency: structure.currency,
            calculation_trace: {
              basic_minor: basic,
              hra_minor: hra,
              employee_pf_minor: statutory.employee_pf_minor,
              employer_pf_minor: statutory.employer_pf_minor,
              employee_esic_minor: statutory.employee_esic_minor,
              employer_esic_minor: statutory.employer_esic_minor,
              pt_minor: statutory.pt_minor,
              tds_minor: statutory.tds_minor,
              employee_country_code: country_code,
              statutory_policy_name: statutory_policy.name,
              pf_employee_rate: statutory_policy.pf_employee_rate.to_s,
              pf_employer_rate: statutory_policy.pf_employer_rate.to_s,
              attendance_source: attendance.source,
              statutory_policy_id: statutory.policy&.id
            }.to_json
          )
        end

        @payroll_run.update!(status: :exceptions) if @payroll_run.payroll_items.where(status: :exception).exists?
        @payroll_run.recalculate_totals!
      end
    end
  end
end
