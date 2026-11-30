module Api
  module V1
    class AttendanceImportsController < ApplicationController
      before_action :authenticate_api_user!
      before_action :require_hr!

      def index
        imports = AttendanceImport.where(organization_id: organization_scope_id).order(created_at: :desc)
        pagy, records = paginated(imports)
        return if performed?

        render json: { data: records.map { |record| import_json(record) }, meta: pagination_meta(pagy) }
      end

      def show
        record = scoped_imports.find(params[:id])
        pagy, records = paginated(record.attendance_records.includes(:employee).order(:id))
        return if performed?

        render json: import_json(record).merge(
          records: records.map { |item| attendance_json(item) },
          record_count: record.attendance_records.count,
          meta: pagination_meta(pagy)
        )
      end

      def create
        records = params.require(:records)
        unless records.is_a?(Array)
          return render json: { error: { code: "invalid_attendance_records", message: "Records must be an array" } }, status: :bad_request
        end
        permitted_records = records.map do |record|
          if record.is_a?(ActionController::Parameters)
            record.permit(:employee_id, :employee_number, :present_days, :lop_days, :compoff_days, :external_id).to_h
          elsif record.is_a?(Hash)
            record.slice(:employee_id, "employee_id", :employee_number, "employee_number", :present_days, "present_days", :lop_days, "lop_days", :compoff_days, "compoff_days", :external_id, "external_id")
          else
            record
          end
        end
        operation = enqueue_background_operation!(
          operation_type: "import_attendance",
          organization: scoped_organization,
          payload: {
            period: params.require(:period),
            source: params[:source],
            records: permitted_records,
            notes: params[:notes]
          }
        )
        render json: background_operation_json(operation), status: :accepted
      end

      private

      def scoped_imports
        scope = AttendanceImport.all
        scope = scope.where(organization_id: current_user.organization_id) unless current_user.super_admin?
        scope
      end

      def import_json(record)
        {
          id: record.id,
          organization_id: record.organization_id,
          period: record.period,
          source: record.source,
          status: record.status,
          record_count: record.record_count,
          error_count: record.error_count,
          notes: record.notes,
          created_at: record.created_at
        }
      end

      def attendance_json(item)
        {
          id: item.id,
          employee_id: item.employee_id,
          employee_name: item.employee.name,
          employee_number: item.employee.employee_number,
          employee_country_code: item.employee.country_code,
          period: item.period,
          present_days: item.present_days,
          lop_days: item.lop_days,
          compoff_days: item.compoff_days,
          source: item.source,
          external_id: item.external_id,
          status: item.status,
          submitted_by: item.submitted_by&.email,
          reviewed_by: item.reviewed_by&.email,
          reviewed_at: item.reviewed_at,
          review_notes: item.review_notes
        }
      end
    end
  end
end
