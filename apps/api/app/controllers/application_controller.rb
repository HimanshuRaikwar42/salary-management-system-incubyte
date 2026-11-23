class ApplicationController < ActionController::API
  include ApiErrorHandling

  private

  def authenticate_api_user!
    authenticate_user!
    return unless current_user
    return if performed?
    return if current_user.active? && (current_user.super_admin? || current_user.organization&.active?)

    render json: { error: { code: "account_inactive", message: "This account or its organization is inactive" } }, status: :unauthorized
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

  def organization_scope_id
    current_user.super_admin? ? params[:organization_id] : current_user.organization_id
  end

  def scoped_organization
    Organization.find(organization_scope_id)
  end

  def require_hr!
    return if current_user.hr? || current_user.admin? || current_user.super_admin?

    render json: { error: { code: "forbidden", message: "HR or higher access required" } }, status: :forbidden
  end

  def require_employee!
    return if current_user.employee? && current_user.employee&.active?

    render json: { error: { code: "forbidden", message: "An active employee account is required" } }, status: :forbidden
  end

  def require_admin!
    return if current_user.admin? || current_user.super_admin?

    render json: { error: { code: "forbidden", message: "Administrator or super administrator access required" } }, status: :forbidden
  end

  def require_super_admin!
    return if current_user.super_admin?

    render json: { error: { code: "forbidden", message: "Super administrator access required" } }, status: :forbidden
  end
end
