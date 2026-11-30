module Api
  module V1
    class StatutoryPoliciesController < ApplicationController
      before_action :authenticate_api_user!
      before_action :require_hr!
      before_action :require_admin!, only: [ :create, :update, :activate, :deactivate, :destroy ]

      def index
        policies = StatutoryPolicy.where(organization_id: organization_scope_id).order(effective_from: :desc)
        policies = policies.where(country_code: params[:country_code].to_s.upcase) if params[:country_code].present?
        pagy, records = paginated(policies)
        return if performed?

        render json: {
          data: records.map { |policy| policy_json(policy) },
          meta: pagination_meta(pagy),
          countries: StatutoryPolicy.where(organization_id: organization_scope_id).distinct.order(:country_code).pluck(:country_code)
        }
      end

      def show
        render json: policy_json(find_policy)
      end

      def create
        policy = scoped_organization.statutory_policies.create!(policy_params.merge(status: :draft))
        AuditLogger.record(action: "statutory_policy.created", actor: current_user, organization: policy.organization, subject: policy)
        render json: policy_json(policy), status: :created
      end

      def update
        policy = find_policy
        previous_values = policy.attributes.slice(*policy_params.keys)
        policy.update!(policy_params)
        AuditLogger.record(
          action: "statutory_policy.updated",
          actor: current_user,
          organization: policy.organization,
          subject: policy,
          metadata: { changes: policy.saved_changes, previous_values: previous_values }
        )
        render json: policy_json(policy)
      end

      def deactivate
        policy = find_policy
        raise DomainError, "Policy is already deactivated" if policy.archived?

        policy.update!(status: :archived)
        AuditLogger.record(action: "statutory_policy.deactivated", actor: current_user, organization: policy.organization, subject: policy)
        render json: policy_json(policy)
      end

      def destroy
        policy = find_policy
        AuditLogger.record(
          action: "statutory_policy.deleted",
          actor: current_user,
          organization: policy.organization,
          subject: policy,
          metadata: policy.attributes
        )
        policy.destroy!
        head :no_content
      end

      def activate
        policy = find_policy
        raise DomainError, "Only draft statutory policies can be activated" unless policy.draft?
        raise DomainError, "Policy effective end date must be on or after its start date" if policy.effective_to.present? && policy.effective_to < policy.effective_from

        StatutoryPolicy.transaction do
          active_policies = StatutoryPolicy.where(
            organization: policy.organization,
            country_code: policy.country_code,
            status: :active
          ).where.not(id: policy.id)
          if active_policies.where("effective_from >= ?", policy.effective_from).exists?
            raise DomainError, "A policy effective on or after this date is already active"
          end
          active_policies.find_each do |existing|
            existing.update!(
              status: :archived,
              effective_to: [ existing.effective_to, policy.effective_from - 1.day ].compact.min
            )
          end
          policy.update!(status: :active)
        end
        AuditLogger.record(action: "statutory_policy.activated", actor: current_user, organization: policy.organization, subject: policy)
        render json: policy_json(policy.reload)
      end

      private

      def find_policy
        scope = StatutoryPolicy.all
        scope = scope.where(organization_id: current_user.organization_id) unless current_user.super_admin?
        scope.find(params[:id])
      end

      def policy_params
        params.permit(
          :name, :country_code, :effective_from, :effective_to,
          :pf_enabled, :pf_employee_rate, :pf_employer_rate, :pf_wage_ceiling_minor,
          :esic_enabled, :esic_employee_rate, :esic_employer_rate, :esic_wage_ceiling_minor,
          :pt_enabled, :pt_amount_minor, :pt_threshold_minor, :tds_enabled, :tds_rate, :notes
        )
      end

      def policy_json(policy)
        {
          id: policy.id,
          organization_id: policy.organization_id,
          name: policy.name,
          country_code: policy.country_code,
          effective_from: policy.effective_from,
          effective_to: policy.effective_to,
          status: policy.status,
          pf_enabled: policy.pf_enabled,
          pf_employee_rate: policy.pf_employee_rate.to_s,
          pf_employer_rate: policy.pf_employer_rate.to_s,
          pf_wage_ceiling_minor: policy.pf_wage_ceiling_minor,
          esic_enabled: policy.esic_enabled,
          esic_employee_rate: policy.esic_employee_rate.to_s,
          esic_employer_rate: policy.esic_employer_rate.to_s,
          esic_wage_ceiling_minor: policy.esic_wage_ceiling_minor,
          pt_enabled: policy.pt_enabled,
          pt_amount_minor: policy.pt_amount_minor,
          pt_threshold_minor: policy.pt_threshold_minor,
          tds_enabled: policy.tds_enabled,
          tds_rate: policy.tds_rate.to_s,
          notes: policy.notes
        }
      end
    end
  end
end
