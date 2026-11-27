class BackgroundOperation < ApplicationRecord
  belongs_to :organization
  belongs_to :actor, class_name: "User", optional: true
  belongs_to :resource, polymorphic: true, optional: true

  enum :status, { queued: 0, running: 1, completed: 2, failed: 3 }

  serialize :payload, coder: JSON, type: Hash

  validates :operation_type, presence: true

  scope :active, -> { where(status: [ :queued, :running ]) }

  def self.enqueue!(operation_type:, organization:, actor:, resource: nil, payload: {})
    operation = nil
    organization.with_lock do
      if resource && active.where(organization: organization, resource: resource, operation_type: operation_type).exists?
        raise DomainError, "This operation is already in progress"
      end

      operation = create!(
        operation_type: operation_type,
        organization: organization,
        actor: actor,
        resource: resource,
        payload: payload
      )
    end

    ProcessBackgroundOperationJob.perform_later(operation.id)
    operation
  rescue StandardError => error
    raise if error.is_a?(DomainError)

    operation&.update!(status: :failed, error_message: "Unable to queue this operation. Confirm that the job queue is available and try again.")
    raise
  end
end
