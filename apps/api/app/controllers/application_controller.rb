class ApplicationController < ActionController::API
  include ApiErrorHandling

  private

  def authenticate_api_user!
    authenticate_user!
  end

  def authorize_super_admin!
    authenticate_api_user!
    render json: { error: { code: "forbidden", message: "Super administrator access required" } }, status: :forbidden unless current_user.super_admin?
  end

  def authorize_admin!
    authenticate_api_user!
    render json: { error: { code: "forbidden", message: "Administrator or HR access required" } }, status: :forbidden unless current_user.admin? || current_user.super_admin?
  end

  def authorize_hr_or_higher!
    authenticate_api_user!
  end

  def accessible_organization!(organization_id)
    authenticate_api_user!
    return if current_user.super_admin?

    unless current_user.organization_id.to_s == organization_id.to_s
      render json: { error: { code: "forbidden", message: "Organization access denied" } }, status: :forbidden
    end
  end
end
