class BackgroundOperation < ApplicationRecord
  belongs_to :organization
  belongs_to :actor, class_name: "User", optional: true
  belongs_to :resource, polymorphic: true, optional: true

  enum :status, { queued: 0, running: 1, completed: 2, failed: 3 }

  serialize :payload, coder: JSON, type: Hash

  validates :operation_type, presence: true

  scope :active, -> { where(status: [:queued, :running]) }

  def self.enqueue!(operation_type:, organization:, actor:, resource: nil, payload: {})
    operation = create!(
      operation_type: operation_type,
      organization: organization,
      actor: actor,
      resource: resource,
      payload: payload
    )
    ProcessBackgroundOperationJob.perform_later(operation.id)
    operation
  rescue StandardError => error
    operation&.update!(status: :failed, error_message: "Unable to queue this operation. Confirm that the job queue is available and try again.")
    raise
  end
end
