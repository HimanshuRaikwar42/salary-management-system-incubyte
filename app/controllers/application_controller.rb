class ApplicationController < ActionController::API
  include ApiErrorHandling
  include Pagy::Method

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
    authorize_api_access!(:super_admin_access, "Super administrator access required")
  end

  def authorize_admin!
    authenticate_api_user!
    authorize_api_access!(:admin_access, "Administrator or HR access required")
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
    authorize_api_access!(:hr_access, "HR or higher access required")
  end

  def require_employee!
    authorize_api_access!(:employee_self_service, "An active employee account is required")
  end

  def require_admin!
    authorize_api_access!(:admin_access, "Administrator or super administrator access required")
  end

  def require_super_admin!
    authorize_api_access!(:super_admin_access, "Super administrator access required")
  end

  def authorize_api_access!(action, message)
    authorize! action, :api
  rescue CanCan::AccessDenied
    render json: { error: { code: "forbidden", message: message } }, status: :forbidden
  end

  def paginated(scope, default_per_page: 25)
    page = Integer(params.fetch(:page, "1"), 10)
    per_page = Integer(params.fetch(:per_page, default_per_page.to_s), 10)
    raise ArgumentError, "invalid pagination" unless page.positive? && per_page.positive? && per_page <= 100

    pagy, records = pagy(:offset, scope, page: page, limit: per_page)
    [ pagy, records ]
  rescue ArgumentError
    render json: { error: { code: "invalid_pagination", message: "Page must be positive and per_page must be between 1 and 100" } }, status: :bad_request
    [ nil, [] ]
  end

  def pagination_meta(pagy)
    return nil unless pagy

    { page: pagy.page, per_page: pagy.limit, total: pagy.count, total_pages: pagy.last }
  end

  def paginate(scope, default_per_page: 25)
    pagy, records = paginated(scope, default_per_page: default_per_page)
    response.headers["X-Page"] = pagy.page.to_s if pagy
    response.headers["X-Per-Page"] = pagy.limit.to_s if pagy
    response.headers["X-Total"] = pagy.count.to_s if pagy
    response.headers["X-Total-Pages"] = pagy.last.to_s if pagy
    records
  end

  def enqueue_background_operation!(operation_type:, organization:, actor: current_user, resource: nil, payload: {})
    BackgroundOperation.enqueue!(
      operation_type: operation_type,
      organization: organization,
      actor: actor,
      resource: resource,
      payload: payload
    )
  end

  def background_operation_json(operation)
    {
      id: operation.id,
      organization_id: operation.organization_id,
      operation_type: operation.operation_type,
      status: operation.status,
      resource_type: operation.resource_type,
      resource_id: operation.resource_id,
      error_message: operation.error_message,
      created_at: operation.created_at,
      started_at: operation.started_at,
      completed_at: operation.completed_at
    }
  end
end
