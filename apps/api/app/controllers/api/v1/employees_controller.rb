module Api
  module V1
    class EmployeesController < ApplicationController
      before_action :authenticate_api_user!, only: [:index, :show]

      def index
        organization_id = current_user.super_admin? ? params[:organization_id] : current_user.organization_id
        scope = Employee.includes(:organization).where(organization_id: organization_id)
        scope = scope.where("first_name LIKE ? OR last_name LIKE ? OR employee_number LIKE ?", "%#{params[:search]}%", "%#{params[:search]}%", "%#{params[:search]}%") if params[:search].present?

        page = Integer(params.fetch(:page, "1"), 10)
        per_page = Integer(params.fetch(:per_page, "25"), 10)
        return render json: { error: { code: "invalid_pagination", message: "Page must be positive and per_page must be between 1 and 100" } }, status: :bad_request if page < 1 || per_page < 1 || per_page > 100

        employees = scope.order(:employee_number).offset((page - 1) * per_page).limit(per_page)
        total = scope.count
        render json: {
          data: employees.map { |employee| employee_json(employee) },
          meta: { page: page, per_page: per_page, total: total, total_pages: (total.to_f / per_page).ceil }
        }
      rescue ArgumentError
        render json: { error: { code: "invalid_pagination", message: "Page and per_page must be integers" } }, status: :bad_request
      end

      def show
        scope = Employee.where(id: params[:id])
        scope = scope.where(organization_id: current_user.organization_id) unless current_user.super_admin?
        employee = scope.includes(:salary_profile, :salary_structures).first!
        render json: employee_json(employee).merge(
          salary_profile: employee.salary_profile&.attributes&.slice("status", "pf_applicable", "esic_applicable", "salary_account")
        )
      end

      private

      def employee_json(employee)
        {
          id: employee.id,
          organization_id: employee.organization_id,
          employee_number: employee.employee_number,
          name: [employee.first_name, employee.last_name].compact_blank.join(" "),
          email: employee.email,
          employment_status: employee.employment_status,
          joining_date: employee.joining_date
        }
      end
    end
  end
end
