class PaymentBatchService
  def self.create!(payroll_run:, actor:, bank_format: "neft_csv")
    new(payroll_run:, actor:, bank_format:).create!
  end

  def initialize(payroll_run:, actor:, bank_format:)
    @payroll_run = payroll_run
    @actor = actor
    @bank_format = bank_format
  end

  def create!
    batch = nil
    raise DomainError, "Unsupported bank export format" unless @bank_format == "neft_csv"

    PaymentBatch.transaction do
      @payroll_run.with_lock do
        raise DomainError, "Payroll must be locked before creating a payment batch" unless @payroll_run.locked?
        raise DomainError, "A payment batch already exists for this payroll run" if PaymentBatch.exists?(payroll_run_id: @payroll_run.id)

        batch = PaymentBatch.create!(
          organization: @payroll_run.organization,
          payroll_run: @payroll_run,
          bank_format: @bank_format,
          currency: @payroll_run.organization.default_currency || "USD",
          created_by: @actor,
          status: :generated
        )

        @payroll_run.payroll_items.includes(employee: :salary_profile).find_each do |item|
          next if item.exception?

          profile = item.employee.salary_profile
          missing = profile.nil? || !profile.verified? || profile.encrypted_account_number.blank? || profile.ifsc.blank? || profile.salary_account != true
          PaymentBatchItem.create!(
            payment_batch: batch,
            payroll_item: item,
            employee: item.employee,
            amount_minor: item.net_minor,
            account_name: profile&.account_name.presence || item.employee.name,
            account_number: missing ? nil : profile.encrypted_account_number,
            account_number_masked: mask(profile&.encrypted_account_number),
            ifsc: profile&.ifsc,
            status: missing ? :missing_bank : :payable,
            failure_reason: missing ? "Missing verified bank details" : nil
          )
        end

        items = batch.payment_batch_items
        batch.update!(
          item_count: items.count,
          payable_count: items.payable.count,
          total_minor: items.payable.sum(:amount_minor),
          exported_at: Time.current,
          status: :exported
        )
      end
    end

    AuditLogger.record(
      action: "payment_batch.created",
      actor: @actor,
      organization: @payroll_run.organization,
      subject: batch,
      metadata: { payroll_run_id: @payroll_run.id, total_minor: batch.total_minor }
    )
    batch
  end

  def self.mark_paid!(batch, actor:, payment_reference: nil)
    PaymentBatch.transaction do
      batch.with_lock do
        raise DomainError, "Only exported payment batches can be marked paid" unless batch.exported?
        raise DomainError, "Payment batch has no payable items" unless batch.payment_batch_items.payable.exists?
        raise DomainError, "Batch has items that cannot be paid" if batch.payment_batch_items.where(status: :missing_bank).exists?

        batch.update!(status: :paid, paid_at: Time.current, paid_by: actor, payment_reference: payment_reference)
        batch.payment_batch_items.payable.update_all(status: PaymentBatchItem.statuses[:paid], updated_at: Time.current)
        batch.payroll_run.update!(status: :paid)
      end
    end
    AuditLogger.record(action: "payment_batch.paid", actor: actor, organization: batch.organization, subject: batch, metadata: { payment_reference: batch.payment_reference })
    batch.reload
  end

  private

  def mask(number)
    return nil if number.blank?
    visible = number.to_s[-4, 4]
    "#{'*' * [number.to_s.length - 4, 0].max}#{visible}"
  end
end
