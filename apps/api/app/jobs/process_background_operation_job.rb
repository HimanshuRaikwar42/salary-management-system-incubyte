class ProcessBackgroundOperationJob < ApplicationJob
  queue_as :default
  sidekiq_options retry: 5

  discard_on DomainError

  def perform(operation_id)
    operation = BackgroundOperation.find(operation_id)
    operation.with_lock do
      return if operation.completed?

      operation.update!(status: :running, started_at: Time.current, completed_at: nil, error_message: nil)
      resource = execute(operation)
      operation.update!(
        status: :completed,
        resource: resource,
        completed_at: Time.current
      )
    end
  rescue StandardError => error
    PayrollRun.where(id: operation&.resource_id).update_all(processing: false, updated_at: Time.current) if %w[prepare_payroll recalculate_payroll lock_payroll].include?(operation&.operation_type)
    operation&.update!(
      status: :failed,
      completed_at: Time.current,
      error_message: error.is_a?(DomainError) ? error.message : "The operation failed unexpectedly. Please contact an administrator."
    )
    raise
  end

  private

  def execute(operation)
    actor = operation.actor
    payload = operation.payload || {}

    case operation.operation_type
    when "prepare_payroll", "recalculate_payroll"
      run = PayrollRun.find(operation.resource_id)
      PayrollPreparationService.call(run)
      AuditLogger.record(
        action: operation.operation_type == "prepare_payroll" ? "payroll_run.prepared" : "payroll_run.recalculated",
        actor: actor,
        organization: run.organization,
        subject: run
      )
      run.update!(processing: false)
      run.reload
    when "lock_payroll"
      run = PayrollRun.find(operation.resource_id)
      PayrollStateService.lock!(run, actor: actor)
      run.update!(processing: false)
      run.reload
    when "create_payment_batch"
      run = PayrollRun.find(payload.fetch("payroll_run_id"))
      PaymentBatchService.create!(
        payroll_run: run,
        actor: actor,
        bank_format: payload.fetch("bank_format", "neft_csv")
      )
    when "mark_payment_batch_paid"
      batch = PaymentBatch.find(operation.resource_id)
      PaymentBatchService.mark_paid!(
        batch,
        actor: actor,
        payment_reference: payload["payment_reference"]
      )
    when "import_attendance"
      Attendance::ImportService.call(
        organization: operation.organization,
        period: payload.fetch("period"),
        source: payload["source"],
        records: payload.fetch("records"),
        actor: actor,
        notes: payload["notes"]
      )
    else
      raise DomainError, "Unsupported background operation"
    end
  end
end
