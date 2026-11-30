module Api
  module V1
    class OrganizationsController < ApplicationController
      before_action :authenticate_api_user!
      before_action :require_super_admin!, except: [ :index, :show ]

      def index
        organizations = current_user.super_admin? ? Organization.all : Organization.where(id: current_user.organization_id)
        organizations = organizations.active unless params[:include_archived] == "true"
        organizations = organizations.order(:name)
        pagy, records = paginated(organizations)
        return if performed?

        render json: { data: records.map { |organization| organization_json(organization) }, meta: pagination_meta(pagy) }
      end

      def show
        organization = accessible_organizations.find(params[:id])
        render json: organization_json(organization).merge(
          employee_count: organization.employees.count,
          payroll_run_count: PayrollRun.where(organization: organization).count,
          user_count: organization.users.count
        )
      end

      def create
        organization = Organization.create!(organization_params)
        AuditLogger.record(action: "organization.created", actor: current_user, organization: organization, subject: organization)
        render json: organization_json(organization), status: :created
      end

      def update
        organization = Organization.find(params[:id])
        organization.update!(organization_params)
        AuditLogger.record(action: "organization.updated", actor: current_user, organization: organization, subject: organization)
        render json: organization_json(organization)
      end

      def destroy
        organization = Organization.find(params[:id])
        raise DomainError, "The organization with the current Super Admin account cannot be archived" if organization.users.super_admin.exists?

        organization.update!(status: :archived)
        AuditLogger.record(action: "organization.archived", actor: current_user, organization: organization, subject: organization)
        render json: organization_json(organization)
      end

      private

      def accessible_organizations
        current_user.super_admin? ? Organization.all : Organization.where(id: current_user.organization_id)
      end

      def organization_params
        params.permit(
          :name, :legal_name, :country_code, :default_currency, :timezone, :status,
          :address_line1, :address_line2, :city, :state, :postal_code, :phone, :email, :website
        )
      end

      def organization_json(organization)
        {
          id: organization.id,
          name: organization.name,
          legal_name: organization.legal_name,
          country_code: organization.country_code,
          default_currency: organization.default_currency,
          timezone: organization.timezone,
          status: organization.status,
          address_line1: organization.address_line1,
          address_line2: organization.address_line2,
          city: organization.city,
          state: organization.state,
          postal_code: organization.postal_code,
          phone: organization.phone,
          email: organization.email,
          website: organization.website
        }
      end
    end
  end
end
