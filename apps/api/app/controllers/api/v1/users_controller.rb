module Api
  module V1
    class UsersController < ApplicationController
      before_action :authenticate_api_user!
      before_action :require_admin!

      def index
        scope = User.includes(:organization).order(:email)
        scope = scope.where(organization_id: current_user.organization_id) unless current_user.super_admin?
        scope = scope.where(organization_id: params[:organization_id]) if current_user.super_admin? && params[:organization_id].present?
        render json: scope.map { |user| user_json(user) }
      end

      def create
        organization = organization_for_create
        role = permitted_role
        user = User.create!(
          organization: organization,
          role: role,
          email: user_params.fetch(:email),
          password: user_params.fetch(:password),
          password_confirmation: user_params.fetch(:password_confirmation, user_params.fetch(:password))
        )
        AuditLogger.record(action: "user.created", actor: current_user, organization: organization, subject: user)
        render json: user_json(user), status: :created
      end

      def update
        user = manageable_user
        attributes = user_params.except(:organization_id, :role, :password_confirmation)
        attributes[:password_confirmation] = user_params[:password_confirmation] if user_params[:password].present? && user_params[:password_confirmation].present?
        if current_user.super_admin?
          attributes[:organization] = Organization.active.find(user_params[:organization_id]) if user_params[:organization_id].present?
          attributes[:role] = permitted_role if user_params[:role].present?
        end
        user.update!(attributes)
        AuditLogger.record(action: "user.updated", actor: current_user, organization: user.organization, subject: user)
        render json: user_json(user)
      end

      def destroy
        user = manageable_user
        raise DomainError, "You cannot deactivate your own account" if user.id == current_user.id

        user.update!(active: false)
        AuditLogger.record(action: "user.deactivated", actor: current_user, organization: user.organization, subject: user)
        render json: user_json(user)
      end

      private

      def user_params
        params.permit(:organization_id, :role, :email, :password, :password_confirmation, :active)
      end

      def organization_for_create
        if current_user.super_admin?
          Organization.active.find(user_params.fetch(:organization_id))
        else
          raise DomainError, "Administrators can only add HR users" unless user_params[:role].to_s == "hr"

          Organization.active.find(current_user.organization_id)
        end
      end

      def permitted_role
        requested_role = user_params.fetch(:role).to_s
        permitted_roles = current_user.super_admin? ? %w[admin hr] : %w[hr]
        raise DomainError, "Only Admin or HR accounts can be provisioned" unless permitted_roles.include?(requested_role)

        requested_role
      end

      def manageable_user
        scope = User.where.not(role: User.roles.fetch("super_admin"))
        scope = scope.where(organization_id: current_user.organization_id, role: User.roles.fetch("hr")) unless current_user.super_admin?
        scope.find(params[:id])
      end

      def user_json(user)
        {
          id: user.id,
          organization_id: user.organization_id,
          organization_name: user.organization&.name,
          email: user.email,
          role: user.role,
          active: user.active,
          created_at: user.created_at
        }
      end
    end
  end
end
