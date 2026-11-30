module Api
  module V1
    class PaymentBatchesController < ApplicationController
      before_action :authenticate_api_user!
      before_action :require_hr!
      before_action :require_admin!, only: [ :create, :export, :refresh_bank_details, :pay ]

      def index
        batches = PaymentBatch.includes(:payroll_run).where(organization_id: organization_scope_id).order(created_at: :desc)
        pagy, records = paginated(batches)
        return if performed?

        render json: { data: records.map { |batch| batch_json(batch) }, meta: pagination_meta(pagy) }
      end

      def show
        batch = find_batch
        pagy, items = paginated(batch.payment_batch_items.includes(:employee).order(:id))
        return if performed?

        render json: batch_json(batch).merge(
          items: items.map { |item| item_json(item) },
          item_count: batch.payment_batch_items.count,
          meta: pagination_meta(pagy)
        )
      end

      def create
        run = payroll_runs.find(params[:payroll_run_id])
        raise DomainError, "A payment batch already exists for this payroll run" if PaymentBatch.exists?(payroll_run_id: run.id)

        operation = enqueue_background_operation!(
          operation_type: "create_payment_batch",
          organization: run.organization,
          resource: run,
          payload: { payroll_run_id: run.id, bank_format: params.fetch(:bank_format, "neft_csv") }
        )
        render json: background_operation_json(operation), status: :accepted
      end

      def export
        batch = find_batch
        csv = batch.export_csv.presence || BankExportService.render(batch)
        AuditLogger.record(action: "payment_batch.exported", actor: current_user, organization: batch.organization, subject: batch)
        send_data csv,
                  filename: "payment-batch-#{batch.id}-#{batch.payroll_run.period}.csv",
                  type: "text/csv",
                  disposition: "attachment"
      end

      def refresh_bank_details
        batch = find_batch
        result = PaymentBatchService.refresh_bank_details!(batch, actor: current_user)
        render json: batch_json(result)
      end

      def pay
        batch = find_batch
        operation = enqueue_background_operation!(
          operation_type: "mark_payment_batch_paid",
          organization: batch.organization,
          resource: batch,
          payload: { payment_reference: params[:payment_reference] }
        )
        render json: background_operation_json(operation), status: :accepted
      end

      private

      def payroll_runs
        scope = PayrollRun.all
        scope = scope.where(organization_id: current_user.organization_id) unless current_user.super_admin?
        scope
      end

      def find_batch
        scope = PaymentBatch.includes(:payroll_run, payment_batch_items: :employee)
        scope = scope.where(organization_id: current_user.organization_id) unless current_user.super_admin?
        scope.find(params[:id])
      end

      def batch_json(batch)
        {
          id: batch.id,
          payroll_run_id: batch.payroll_run_id,
          period: batch.payroll_run.period,
          status: batch.status,
          bank_format: batch.bank_format,
          item_count: batch.item_count,
          payable_count: batch.payable_count,
          missing_bank_count: batch.payment_batch_items.missing_bank.count,
          total_minor: batch.total_minor,
          currency: batch.currency,
          exported_at: batch.exported_at,
          paid_at: batch.paid_at,
          payment_reference: batch.payment_reference
        }
      end

      def item_json(item)
        {
          id: item.id,
          employee_id: item.employee_id,
          employee_name: item.employee.name,
          employee_number: item.employee.employee_number,
          amount_minor: item.amount_minor,
          account_number_masked: item.account_number_masked,
          ifsc: item.ifsc,
          status: item.status,
          failure_reason: item.failure_reason
        }
      end
    end
  end
end
