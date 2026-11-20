module Api
  module V1
    class OrganizationsController < ApplicationController
      before_action :authenticate_api_user!, only: [:index, :show]

      def index
        organizations = current_user.super_admin? ? Organization.order(:name) : Organization.where(id: current_user.organization_id).order(:name)
        render json: organizations.map { |organization| organization_json(organization) }
      end

      def show
        organization = Organization.find(params[:id])
        unless current_user.super_admin? || organization.id == current_user.organization_id
          return render json: { error: { code: "forbidden", message: "Organization access denied" } }, status: :forbidden
        end
        render json: organization_json(organization).merge(
          employee_count: organization.employees.count,
          payroll_run_count: PayrollRun.where(organization: organization).count
        )
      end

      private

      def organization_json(organization)
        {
          id: organization.id,
          name: organization.name,
          legal_name: organization.legal_name,
          country_code: organization.country_code,
          default_currency: organization.default_currency,
          status: organization.status
        }
      end
    end
  end
end
