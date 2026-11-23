module Api
  module V1
    class SalaryStructuresController < ApplicationController
      before_action :authenticate_api_user!
      before_action :require_hr!, only: [:create, :update]
      before_action :require_admin!, only: [:approve]

      def index
        scope = SalaryStructure.includes(:employee).where(organization_id: organization_scope_id).order(effective_from: :desc)
        scope = scope.where(employee_id: params[:employee_id]) if params[:employee_id].present?
        scope = scope.where(status: params[:status]) if params[:status].present?
        page = Integer(params.fetch(:page, "1"), 10)
        per_page = Integer(params.fetch(:per_page, "25"), 10)
        return render json: { error: { code: "invalid_pagination", message: "Page must be positive and per_page must be between 1 and 100" } }, status: :bad_request if page < 1 || per_page < 1 || per_page > 100

        records = scope.offset((page - 1) * per_page).limit(per_page)
        total = scope.count
        render json: {
          data: records.map { |structure| structure_json(structure) },
          meta: { page: page, per_page: per_page, total: total, total_pages: (total.to_f / per_page).ceil }
        }
      rescue ArgumentError
        render json: { error: { code: "invalid_pagination", message: "Page and per_page must be integers" } }, status: :bad_request
      end

      def show
        structure = find_structure
        render json: structure_json(structure).merge(
          employee: {
            id: structure.employee.id,
            name: structure.employee.name,
            employee_number: structure.employee.employee_number,
            email: structure.employee.email,
            department: structure.employee.department,
            designation: structure.employee.designation
          },
          organization: {
            id: structure.organization.id,
            name: structure.organization.name,
            country_code: structure.organization.country_code,
            default_currency: structure.organization.default_currency
          },
          approval: {
            approved_at: structure.approved_at,
            approved_by: structure.approved_by&.name
          }
        )
      end

      def create
        employee = scoped_employees.find(params[:employee_id])
        structure = SalaryStructureService.create!(
          organization: scoped_organization,
          employee: employee,
          attrs: structure_params,
          actor: current_user
        )
        render json: structure_json(structure), status: :created
      end

      def update
        structure = find_structure
        raise DomainError, "Only pending salary structures can be edited" unless structure.pending?
        structure.update!(structure_params)
        AuditLogger.record(action: "salary_structure.updated", actor: current_user, organization: structure.organization, subject: structure)
        render json: structure_json(structure)
      end

      def approve
        render json: structure_json(SalaryStructureService.approve!(find_structure, actor: current_user))
      end

      private

      def scoped_employees
        Employee.where(organization_id: organization_scope_id)
      end

      def find_structure
        scope = SalaryStructure.where(id: params[:id])
        scope = scope.where(organization_id: current_user.organization_id) unless current_user.super_admin?
        scope.first!
      end

      def structure_params
        params.permit(
          :effective_from, :effective_to, :appraisal_date, :next_appraisal_date,
          :notice_period, :service_agreement, :ctc_minor, :currency, :basic_minor, :hra_minor, :appraisal_note
        )
      end

      def structure_json(structure)
        {
          id: structure.id,
          employee_id: structure.employee_id,
          employee_name: structure.employee.name,
          employee_number: structure.employee.employee_number,
          organization_id: structure.organization_id,
          status: structure.status,
          effective_from: structure.effective_from,
          effective_to: structure.effective_to,
          appraisal_date: structure.appraisal_date,
          next_appraisal_date: structure.next_appraisal_date,
          notice_period: structure.notice_period,
          service_agreement: structure.service_agreement,
          ctc_minor: structure.ctc_minor,
          currency: structure.currency,
          basic_minor: structure.basic_minor,
          hra_minor: structure.hra_minor,
          appraisal_note: structure.appraisal_note,
          approved_at: structure.approved_at
        }
      end
    end
  end
end
