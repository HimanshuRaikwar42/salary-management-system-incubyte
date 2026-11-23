module Api
  module V1
    class SessionsController < ApplicationController
      def create
        user = User.find_for_database_authentication(email: params[:email]&.downcase)
        organization_active = user&.super_admin? || user&.organization&.active?
        if user&.active? && organization_active && user.valid_password?(params[:password])
          sign_in(user, store: false)
          render json: {
            token: request.env["warden-jwt_auth.token"],
            user: { id: user.id, email: user.email, role: user.role, organization_id: user.organization_id }
          }
        else
          render json: { error: { code: "invalid_credentials", message: "Invalid email or password" } }, status: :unauthorized
        end
      end

      def show
        authenticate_api_user!
        return if performed?

        render json: { user: { id: current_user.id, email: current_user.email, role: current_user.role, organization_id: current_user.organization_id } }
      end

      def destroy
        authenticate_user!
        sign_out(current_user)
        head :no_content
      end
    end
  end
end
