module Attendance
  class Resolver
    Result = Struct.new(:present_days, :lop_days, :compoff_days, :payable_days, :source, keyword_init: true)

    def self.call(employee:, period:, period_days:, attendance_record: :lookup)
      new(employee:, period:, period_days:, attendance_record:).call
    end

    def initialize(employee:, period:, period_days:, attendance_record:)
      @employee = employee
      @period = period
      @period_days = period_days.to_d
      @attendance_record = attendance_record
    end

    def call
      record = @attendance_record == :lookup ? AttendanceRecord.find_by(employee: @employee, period: @period) : @attendance_record
      if record
        payable = [ @period_days + record.compoff_days.to_d - record.lop_days.to_d, 0.to_d ].max
        payable = [ @period_days, payable ].min
        return Result.new(
          present_days: record.present_days,
          lop_days: record.lop_days,
          compoff_days: record.compoff_days,
          payable_days: payable,
          source: record.source
        )
      end

      Result.new(
        present_days: @period_days,
        lop_days: 0,
        compoff_days: 0,
        payable_days: @period_days,
        source: "default_full_month"
      )
    end
  end
end
