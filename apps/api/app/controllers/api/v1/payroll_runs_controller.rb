module Api
  module V1
    class PayrollRunsController < ApplicationController
      before_action :authenticate_api_user!
      before_action :require_hr!, only: [:create, :recalculate, :submit]
      before_action :require_admin!, only: [:approve, :lock]

      def index
        runs = PayrollRun.where(organization_id: organization_scope_id).order(created_at: :desc)
        exception_counts = PayrollItem.where(payroll_run_id: runs.map(&:id), status: :exception).group(:payroll_run_id).count
        render json: runs.map { |run| payroll_run_json(run, exception_count: exception_counts[run.id] || 0) }
      end

      def show
        run = scoped_runs.includes(payroll_items: :employee).find(params[:id])
        page = Integer(params.fetch(:page, "1"), 10)
        per_page = Integer(params.fetch(:per_page, "25"), 10)
        if page < 1 || per_page < 1 || per_page > 100
          return render json: { error: { code: "invalid_pagination", message: "Page must be positive and per_page must be between 1 and 100" } }, status: :bad_request
        end
        items = run.payroll_items.includes(:employee).order(:id)
        item_count = items.count
        render json: payroll_run_json(run).merge(
          items: items.offset((page - 1) * per_page).limit(per_page).map { |item| payroll_item_json(item) },
          item_count: item_count,
          organization: {
            id: run.organization.id,
            name: run.organization.name,
            legal_name: run.organization.legal_name,
            country_code: run.organization.country_code,
            default_currency: run.organization.default_currency
          },
          meta: { page: page, per_page: per_page, total: item_count, total_pages: (item_count.to_f / per_page).ceil }
        )
      rescue ArgumentError
        render json: { error: { code: "invalid_pagination", message: "Page and per_page must be integers" } }, status: :bad_request
      end

      def create
        run_type = params.fetch(:run_type, "regular")
        unless PayrollRun.run_types.key?(run_type.to_s)
          return render json: { error: { code: "invalid_run_type", message: "Run type must be regular, final_settlement, or correction" } }, status: :bad_request
        end

        run = PayrollRun.create!(
          organization_id: scoped_organization.id,
          period: params[:period],
          run_type: run_type
        )
        PayrollPreparationService.call(run)
        AuditLogger.record(action: "payroll_run.prepared", actor: current_user, organization: run.organization, subject: run, ip_address: request.remote_ip)
        render json: payroll_run_json(run.reload), status: :created
      rescue ActiveRecord::RecordNotUnique
        render json: { error: { code: "run_already_exists", message: "A run already exists for this organization, period, and type" } }, status: :conflict
      rescue ActiveRecord::RecordInvalid => error
        raise unless error.record.is_a?(PayrollRun) && error.record.errors.of_kind?(:run_type, :taken)

        render json: { error: { code: "run_already_exists", message: "A run already exists for this organization, period, and type" } }, status: :conflict
      end

      def submit
        render json: payroll_run_json(PayrollStateService.submit!(find_run, actor: current_user))
      end

      def recalculate
        run = find_run
        raise DomainError, "Only payroll with unresolved exceptions can be recalculated" unless run.exceptions?

        PayrollPreparationService.call(run)
        AuditLogger.record(action: "payroll_run.recalculated", actor: current_user, organization: run.organization, subject: run, ip_address: request.remote_ip)
        render json: payroll_run_json(run.reload)
      end

      def approve
        render json: payroll_run_json(PayrollStateService.approve!(find_run, actor: current_user))
      end

      def lock
        render json: payroll_run_json(PayrollStateService.lock!(find_run, actor: current_user))
      end

      private

      def scoped_runs
        scope = PayrollRun.all
        scope = scope.where(organization_id: current_user.organization_id) unless current_user.super_admin?
        scope
      end

      def find_run
        scoped_runs.find(params[:id])
      end

      def payroll_run_json(run, exception_count: nil)
        {
          id: run.id,
          organization_id: run.organization_id,
          period: run.period,
          run_type: run.run_type,
          status: run.status,
          headcount: run.headcount,
          exception_count: exception_count || run.exception_count,
          gross_minor: run.gross_minor,
          deductions_minor: run.deductions_minor,
          employer_cost_minor: run.employer_cost_minor,
          net_minor: run.net_minor,
          submitted_at: run.submitted_at,
          locked_at: run.locked_at,
          actions: {
            recalculate: run.exceptions? && (current_user.hr? || current_user.admin? || current_user.super_admin?),
            submit: run.draft? && (current_user.hr? || current_user.admin? || current_user.super_admin?),
            approve: run.submitted? && (current_user.admin? || current_user.super_admin?),
            lock: run.approved? && (current_user.admin? || current_user.super_admin?),
            create_payment_batch: run.locked? && (current_user.admin? || current_user.super_admin?)
          }
        }
      end

      def payroll_item_json(item)
        {
          id: item.id,
          employee_id: item.employee_id,
          employee: item.employee.name,
          employee_number: item.employee.employee_number,
          status: item.status,
          payable_days: item.payable_days,
          lop_days: item.lop_days,
          compoff_days: item.compoff_days,
          gross_minor: item.gross_minor,
          deductions_minor: item.deductions_minor,
          net_minor: item.net_minor,
          currency: item.currency,
          employer_cost_minor: item.employer_cost_minor,
          period_days: item.period_days,
          calculation: parse_trace(item.calculation_trace)
        }
      end

      def parse_trace(raw)
        JSON.parse(raw || "{}")
      rescue JSON::ParserError
        {}
      end
    end
  end
end
