module Api
  module V1
    class HealthController < ApplicationController
      def show
        render json: { status: "ok", application: "payroll-platform" }
      end
    end
  end
end
