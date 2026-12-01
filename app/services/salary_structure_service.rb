class SalaryStructureService
  def self.create!(organization:, employee:, attrs:, actor:)
    structure = nil
    SalaryStructure.transaction do
      structure = employee.salary_structures.create!(
        organization: organization,
        status: :pending,
        effective_from: attrs[:effective_from],
        effective_to: attrs[:effective_to],
        appraisal_date: attrs[:appraisal_date],
        next_appraisal_date: attrs[:next_appraisal_date],
        notice_period: attrs[:notice_period],
        service_agreement: attrs[:service_agreement],
        ctc_minor: attrs[:ctc_minor],
        currency: attrs[:currency].presence || organization.default_currency || "USD",
        basic_minor: attrs[:basic_minor],
        hra_minor: attrs[:hra_minor],
        appraisal_note: attrs[:appraisal_note]
      )
    end
    AuditLogger.record(action: "salary_structure.created", actor: actor, organization: organization, subject: structure, metadata: { employee_id: employee.id })
    structure
  end

  def self.approve!(structure, actor:)
    raise DomainError, "Only pending structures can be approved" unless structure.pending?

    SalaryStructure.transaction do
      close_overlapping!(structure.employee, structure.effective_from, except: structure)
      structure.update!(status: :active, approved_at: Time.current, approved_by: actor.employee)
    end
    AuditLogger.record(action: "salary_structure.approved", actor: actor, organization: structure.organization, subject: structure)
    structure
  end

  def self.close_overlapping!(employee, effective_from, except: nil)
    scope = employee.salary_structures.active.where("effective_to IS NULL OR effective_to >= ?", effective_from)
    scope = scope.where.not(id: except.id) if except
    scope.find_each do |existing|
      closing_on = [ existing.effective_to, effective_from - 1.day ].compact.min
      attrs = { status: :inactive }
      attrs[:effective_to] = closing_on if closing_on && closing_on >= existing.effective_from
      existing.update!(attrs)
    end
  end
end
