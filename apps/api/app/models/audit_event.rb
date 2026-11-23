class AuditEvent < ApplicationRecord
  belongs_to :organization, optional: true
  belongs_to :actor, class_name: "User", optional: true

  serialize :metadata, coder: JSON

  validates :action, presence: true

  scope :recent, -> { order(created_at: :desc) }
end
