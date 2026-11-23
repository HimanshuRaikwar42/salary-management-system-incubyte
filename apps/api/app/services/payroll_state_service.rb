class PayrollStateService
  def self.submit!(run, actor:)
    PayrollRun.transaction do
      run.with_lock do
        raise DomainError, "Payroll can only be submitted from draft" unless run.draft?
        raise DomainError, "Resolve item exceptions before submitting" if run.payroll_items.where(status: :exception).exists?

        run.update!(status: :submitted, submitted_at: Time.current, submitted_by_id: actor.id)
        AuditLogger.record(action: "payroll_run.submitted", actor: actor, organization: run.organization, subject: run)
      end
    end
    run
  end

  def self.approve!(run, actor:)
    PayrollRun.transaction do
      run.with_lock do
        raise DomainError, "Payroll can only be approved after submission" unless run.submitted?
        raise DomainError, "The payroll submitter cannot approve the same run" if run.submitted_by_id == actor.id

        run.update!(status: :approved, approved_by: actor.employee)
        AuditLogger.record(action: "payroll_run.approved", actor: actor, organization: run.organization, subject: run)
      end
    end
    run
  end

  def self.lock!(run, actor:)
    PayrollRun.transaction do
      run.with_lock do
        raise DomainError, "Payroll can only be locked after approval" unless run.approved?
        raise DomainError, "Payroll has item exceptions" if run.payroll_items.where(status: :exception).exists?

        run.update!(status: :locked, locked_at: Time.current, approved_by: actor.employee || run.approved_by)
        PayslipGenerationService.call(run)
        AuditLogger.record(action: "payroll_run.locked", actor: actor, organization: run.organization, subject: run)
      end
    end
    run
  end
end
