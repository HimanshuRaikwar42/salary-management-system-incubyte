module Api
  module V1
    class AuditEventsController < ApplicationController
      before_action :authenticate_api_user!
      before_action :require_hr!
      before_action :require_admin!

      def index
        scope = AuditEvent.includes(:actor).recent
        scope = current_user.super_admin? ? scope.where(organization_id: params[:organization_id] || organization_scope_id) : scope.where(organization_id: current_user.organization_id)
        scope = scope.where(action: params[:event_action]) if params[:event_action].present?
        scope = scope.where(subject_type: params[:subject_type]) if params[:subject_type].present?
        page = Integer(params.fetch(:page, "1").to_s, 10)
        per_page = Integer(params.fetch(:per_page, "25").to_s, 10)
        return render json: { error: { code: "invalid_pagination", message: "Page must be positive and per_page must be between 1 and 100" } }, status: :bad_request if page < 1 || per_page < 1 || per_page > 100

        records = scope.offset((page - 1) * per_page).limit(per_page)
        total = scope.count
        render json: {
          data: records.map { |event| event_json(event) },
          meta: { page: page, per_page: per_page, total: total, total_pages: (total.to_f / per_page).ceil }
        }
      rescue ArgumentError
        render json: { error: { code: "invalid_pagination", message: "Page and per_page must be integers" } }, status: :bad_request
      end

      private

      def event_json(event)
        {
          id: event.id,
          action: event.action,
          actor_email: event.actor&.email,
          subject_type: event.subject_type,
          subject_id: event.subject_id,
          metadata: event.metadata,
          ip_address: event.ip_address,
          created_at: event.created_at
        }
      end
    end
  end
end
