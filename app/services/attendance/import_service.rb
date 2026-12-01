module Attendance
  class ImportService
    def self.call(organization:, period:, source:, records:, actor: nil, notes: nil)
      new(organization:, period:, source:, records:, actor:, notes:).call
    end

    def initialize(organization:, period:, source:, records:, actor:, notes:)
      @organization = organization
      @period = period
      @source = source.presence || "external"
      @records = records.is_a?(Array) ? records : []
      @actor = actor
      @notes = notes
    end

    def call
      raise DomainError, "Attendance records are required" if @records.empty?
      unless @period.to_s.match?(/\A\d{4}-(0[1-9]|1[0-2])\z/)
        raise DomainError, "Period must use the YYYY-MM format with a valid month"
      end

      import = nil
      AttendanceImport.transaction do
        import = AttendanceImport.create!(
          organization: @organization,
          period: @period,
          source: @source,
          status: :received,
          notes: @notes,
          created_by: @actor
        )

        errors = 0
        error_messages = []
        seen_employee_ids = []
        period_date = Date.strptime(@period, "%Y-%m")
        period_days = Time.days_in_month(period_date.month, period_date.year)

        @records.each_with_index do |row, index|
          unless row.respond_to?(:to_h)
            errors += 1
            error_messages << "Row #{index + 1}: record must be an object"
            next
          end

          attrs = row.to_h.with_indifferent_access
          employee = find_employee(attrs)
          unless employee
            errors += 1
            error_messages << "Row #{index + 1}: employee was not found in this organization"
            next
          end
          if seen_employee_ids.include?(employee.id)
            errors += 1
            error_messages << "Row #{index + 1}: employee appears more than once"
            next
          end
          seen_employee_ids << employee.id

          if attrs[:present_days].nil? || attrs[:lop_days].nil?
            errors += 1
            error_messages << "Row #{index + 1}: present and loss-of-pay days are required"
            next
          end

          present_days = parse_days(attrs[:present_days])
          lop_days = parse_days(attrs[:lop_days])
          compoff_days = parse_days(attrs[:compoff_days])
          if [ present_days, lop_days, compoff_days ].any?(&:nil?)
            errors += 1
            error_messages << "Row #{index + 1}: attendance days must be numbers between 0 and 31"
            next
          end
          if present_days + lop_days > period_days
            errors += 1
            error_messages << "Row #{index + 1}: present and loss-of-pay days exceed the days in the period"
            next
          end

          record = AttendanceRecord.find_or_initialize_by(employee: employee, period: @period)
          record.assign_attributes(
            organization: @organization,
            attendance_import: import,
            present_days: present_days,
            lop_days: lop_days,
            compoff_days: compoff_days,
            source: @source,
            external_id: attrs[:external_id],
            status: :approved,
            submitted_by: nil,
            reviewed_by: nil,
            reviewed_at: nil,
            review_notes: nil
          )
          record.save!
        end

        import.update!(
          status: errors == @records.length ? :failed : :processed,
          record_count: @records.length - errors,
          error_count: errors,
          notes: [ @notes, *error_messages ].compact.join("\n")
        )
      end

      AuditLogger.record(
        action: "attendance.imported",
        actor: @actor,
        organization: @organization,
        subject: import,
        metadata: { period: @period, source: @source, record_count: import.record_count, error_count: import.error_count }
      )
      import
    end

    private

    def find_employee(attrs)
      if attrs[:employee_id].present?
        @organization.employees.find_by(id: attrs[:employee_id])
      elsif attrs[:employee_number].present?
        @organization.employees.find_by(employee_number: attrs[:employee_number])
      end
    end

    def parse_days(value)
      return BigDecimal("0") if value.nil?

      number = BigDecimal(value.to_s)
      number if number >= 0 && number <= 31
    rescue ArgumentError
      nil
    end
  end
end
