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
            user: session_user_json(user)
          }
        else
          render json: { error: { code: "invalid_credentials", message: "Invalid email or password" } }, status: :unauthorized
        end
      end

      def show
        authenticate_api_user!
        return if performed?

        render json: { user: session_user_json(current_user) }
      end

      def destroy
        authenticate_user!
        sign_out(current_user)
        head :no_content
      end

      private

      def session_user_json(user)
        {
          id: user.id,
          email: user.email,
          role: user.role,
          organization_id: user.organization_id,
          employee_id: user.employee_id,
          employee_name: user.employee&.name,
          employee_number: user.employee&.employee_number,
          employee_country_code: user.employee&.country_code
        }
      end
    end
  end
end
