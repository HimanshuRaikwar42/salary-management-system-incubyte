module Api
  module V1
    class BackgroundOperationsController < ApplicationController
      before_action :authenticate_api_user!
      before_action :require_hr!

      def show
        scope = BackgroundOperation.all
        scope = scope.where(organization_id: current_user.organization_id) unless current_user.super_admin?
        render json: background_operation_json(scope.find(params[:id]))
      end
    end
  end
end
