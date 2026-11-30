module Api
  module V1
    class PayrollRunsController < ApplicationController
      before_action :authenticate_api_user!
      before_action :require_hr!
      before_action :require_admin!, only: [ :approve, :lock ]

      def index
        runs = PayrollRun.where(organization_id: organization_scope_id).order(created_at: :desc)
        pagy, records = paginated(runs)
        return if performed?

        exception_counts = PayrollItem.where(payroll_run_id: records.map(&:id), status: :exception).group(:payroll_run_id).count
        render json: {
          data: records.map { |run| payroll_run_json(run, exception_count: exception_counts[run.id] || 0) },
          meta: pagination_meta(pagy),
          summary: {
            run_count: pagy.count,
            exception_count: PayrollItem.where(
              payroll_run_id: PayrollRun.where(id: runs.except(:order).select(:id)),
              status: :exception
            ).count,
            awaiting_approval_count: runs.where(status: [ :draft, :exceptions, :submitted, :approved ]).count
          }
        }
      end

      def show
        run = scoped_runs.includes(payroll_items: :employee).find(params[:id])
        latest_operation = BackgroundOperation.where(
          resource: run,
          operation_type: %w[prepare_payroll recalculate_payroll lock_payroll]
        ).order(created_at: :desc).first
        page = Integer(params.fetch(:page, "1"), 10)
        per_page = Integer(params.fetch(:per_page, "25"), 10)
        if page < 1 || per_page < 1 || per_page > 100
          return render json: { error: { code: "invalid_pagination", message: "Page must be positive and per_page must be between 1 and 100" } }, status: :bad_request
        end
        items = run.payroll_items.includes(:employee).order(:id)
        item_count = items.count
        render json: payroll_run_json(run).merge(
          last_operation: latest_operation && (latest_operation.queued? || latest_operation.running? || latest_operation.failed?) ? background_operation_json(latest_operation) : nil,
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
          run_type: run_type,
          processing: true
        )
        begin
          operation = enqueue_background_operation!(
            operation_type: "prepare_payroll",
            organization: run.organization,
            resource: run
          )
        rescue StandardError
          run.update!(processing: false)
          raise
        end
        render json: background_operation_json(operation), status: :accepted
      rescue ActiveRecord::RecordNotUnique
        render json: { error: { code: "run_already_exists", message: "A run already exists for this organization, period, and type" } }, status: :conflict
      rescue ActiveRecord::RecordInvalid => error
        raise unless error.record.is_a?(PayrollRun) && error.record.errors.of_kind?(:run_type, :taken)

        render json: { error: { code: "run_already_exists", message: "A run already exists for this organization, period, and type" } }, status: :conflict
      end

      def submit
        run = find_run
        raise DomainError, "Payroll is still processing" if run.processing?

        render json: payroll_run_json(PayrollStateService.submit!(run, actor: current_user))
      end

      def recalculate
        run = find_run
        retryable_empty_run = run.draft? && run.headcount.zero?
        raise DomainError, "Only payroll with unresolved exceptions or a failed empty preparation can be recalculated" unless run.exceptions? || retryable_empty_run
        raise DomainError, "Payroll is still processing" if run.processing?

        run.update!(processing: true)
        begin
          operation = enqueue_background_operation!(
            operation_type: "recalculate_payroll",
            organization: run.organization,
            resource: run
          )
        rescue StandardError
          run.update!(processing: false)
          raise
        end
        render json: background_operation_json(operation), status: :accepted
      end

      def approve
        run = find_run
        raise DomainError, "Payroll is still processing" if run.processing?

        render json: payroll_run_json(PayrollStateService.approve!(run, actor: current_user))
      end

      def lock
        run = find_run
        raise DomainError, "Payroll is still processing" if run.processing?
        run.update!(processing: true)
        begin
          operation = enqueue_background_operation!(
            operation_type: "lock_payroll",
            organization: run.organization,
            resource: run
          )
        rescue StandardError
          run.update!(processing: false)
          raise
        end
        render json: background_operation_json(operation), status: :accepted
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
          processing: run.processing?,
          headcount: run.headcount,
          exception_count: exception_count || run.exception_count,
          gross_minor: run.gross_minor,
          deductions_minor: run.deductions_minor,
          employer_cost_minor: run.employer_cost_minor,
          net_minor: run.net_minor,
          submitted_at: run.submitted_at,
          locked_at: run.locked_at,
          actions: {
            recalculate: (run.exceptions? || (run.draft? && run.headcount.zero?)) && !run.processing? && (current_user.hr? || current_user.admin? || current_user.super_admin?),
            submit: run.draft? && !run.processing? && (current_user.hr? || current_user.admin? || current_user.super_admin?),
            approve: run.submitted? && !run.processing? && (current_user.admin? || current_user.super_admin?),
            lock: run.approved? && !run.processing? && (current_user.admin? || current_user.super_admin?),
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
