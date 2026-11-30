class AuditLogger
  def self.record(action:, actor:, organization: nil, subject: nil, metadata: {}, ip_address: nil)
    AuditEvent.create!(
      action: action,
      actor: actor,
      organization: organization || actor&.organization,
      subject_type: subject&.class&.name,
      subject_id: subject&.id,
      metadata: metadata,
      ip_address: ip_address
    )
  end
end
