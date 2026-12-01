module Api
  module V1
    class AttendanceRecordsController < ApplicationController
      before_action :authenticate_api_user!
      before_action :require_hr!, only: [ :approve, :reject ]

      def index
        scope = if current_user.employee?
          AttendanceRecord.where(employee_id: current_user.employee_id)
        else
          AttendanceRecord.where(organization_id: organization_scope_id)
        end
        scope = scope.includes(:employee, :submitted_by, :reviewed_by).order(period: :desc, id: :desc)
        scope = scope.where(period: params[:period]) if params[:period].present?
        page = Integer(params.fetch(:page, "1").to_s, 10)
        per_page = Integer(params.fetch(:per_page, "25").to_s, 10)
        return render json: { error: { code: "invalid_pagination", message: "Page must be positive and per_page must be between 1 and 100" } }, status: :bad_request if page < 1 || per_page < 1 || per_page > 100

        records = scope.offset((page - 1) * per_page).limit(per_page)
        total = scope.count
        render json: {
          data: records.map { |record| attendance_json(record) },
          meta: { page: page, per_page: per_page, total: total, total_pages: (total.to_f / per_page).ceil }
        }
      rescue ArgumentError
        render json: { error: { code: "invalid_pagination", message: "Page and per_page must be integers" } }, status: :bad_request
      end

      def create
        require_employee!
        return if performed?

        employee = current_user.employee
        raise DomainError, "Only active employees can submit attendance" unless employee.active?
        period = params.require(:period).to_s
        raise DomainError, "Period must use the YYYY-MM format with a valid month" unless period.match?(/\A\d{4}-(0[1-9]|1[0-2])\z/)
        raise DomainError, "Attendance cannot be submitted for a future period" if Date.strptime(period, "%Y-%m") > Date.current.beginning_of_month

        record = AttendanceRecord.find_or_initialize_by(employee: employee, period: period)
        save_submission = lambda do
          raise DomainError, "Approved attendance cannot be changed by an employee" if record.persisted? && record.approved?

          record.assign_attributes(
            organization: employee.organization,
            present_days: params.require(:present_days),
            lop_days: params.require(:lop_days),
            compoff_days: params.fetch(:compoff_days, 0),
            source: "employee_self_service",
            attendance_import: nil,
            external_id: nil,
            submitted_by: current_user,
            status: :pending,
            reviewed_by: nil,
            reviewed_at: nil,
            review_notes: nil
          )
          record.save!
        end
        record.persisted? ? record.with_lock(&save_submission) : save_submission.call

        AuditLogger.record(
          action: "attendance.submitted",
          actor: current_user,
          organization: employee.organization,
          subject: record,
          metadata: { period: record.period, country_code: employee.country_code }
        )
        render json: attendance_json(record), status: :created
      end

      def approve
        review_attendance!(:approved)
      end

      def reject
        review_notes = params[:review_notes].to_s.strip
        raise DomainError, "A reason is required when rejecting attendance" if review_notes.blank?

        review_attendance!(:rejected, review_notes:)
      end

      private

      def review_attendance!(status, review_notes: nil)
        record = scoped_records.find(params[:id])
        record.with_lock do
          raise DomainError, "Only pending attendance can be reviewed" unless record.pending?

          record.update!(
            status: status,
            reviewed_by: current_user,
            reviewed_at: Time.current,
            review_notes: review_notes
          )
        end
        AuditLogger.record(
          action: "attendance.#{status}",
          actor: current_user,
          organization: record.organization,
          subject: record,
          metadata: { period: record.period, employee_id: record.employee_id, review_notes: review_notes }
        )
        render json: attendance_json(record)
      end

      def scoped_records
        scope = AttendanceRecord.all
        scope = scope.where(organization_id: current_user.organization_id) unless current_user.super_admin?
        scope
      end

      def attendance_json(record)
        {
          id: record.id,
          employee_id: record.employee_id,
          employee_name: record.employee.name,
          employee_number: record.employee.employee_number,
          employee_country_code: record.employee.country_code,
          period: record.period,
          present_days: record.present_days,
          lop_days: record.lop_days,
          compoff_days: record.compoff_days,
          source: record.source,
          status: record.status,
          submitted_by: record.submitted_by&.email,
          reviewed_by: record.reviewed_by&.email,
          reviewed_at: record.reviewed_at,
          review_notes: record.review_notes
        }
      end
    end
  end
end
