module Api
  module V1
    class OrganizationsController < ApplicationController
      def index
        organizations = Organization.order(:name)
        render json: organizations.map { |organization| organization_json(organization) }
      end

      def show
        organization = Organization.find(params[:id])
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
