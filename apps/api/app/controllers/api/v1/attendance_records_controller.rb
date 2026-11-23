module Api
  module V1
    class AttendanceRecordsController < ApplicationController
      before_action :authenticate_api_user!

      def index
        scope = AttendanceRecord.includes(:employee).where(organization_id: organization_scope_id).order(period: :desc)
        scope = scope.where(period: params[:period]) if params[:period].present?
        page = Integer(params.fetch(:page, "1").to_s, 10)
        per_page = Integer(params.fetch(:per_page, "25").to_s, 10)
        return render json: { error: { code: "invalid_pagination", message: "Page must be positive and per_page must be between 1 and 100" } }, status: :bad_request if page < 1 || per_page < 1 || per_page > 100

        records = scope.offset((page - 1) * per_page).limit(per_page)
        total = scope.count
        render json: {
          data: records.map { |record|
            {
              id: record.id,
              employee_id: record.employee_id,
              employee_name: record.employee.name,
              employee_number: record.employee.employee_number,
              period: record.period,
              present_days: record.present_days,
              lop_days: record.lop_days,
              compoff_days: record.compoff_days,
              source: record.source,
              external_id: record.external_id
            }
          },
          meta: { page: page, per_page: per_page, total: total, total_pages: (total.to_f / per_page).ceil }
        }
      rescue ArgumentError
        render json: { error: { code: "invalid_pagination", message: "Page and per_page must be integers" } }, status: :bad_request
      end
    end
  end
end
