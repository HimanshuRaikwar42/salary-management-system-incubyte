class AttendanceImport < ApplicationRecord
  belongs_to :organization
  belongs_to :created_by, class_name: "User", optional: true
  has_many :attendance_records, dependent: :nullify

  enum :status, { received: 0, processed: 1, failed: 2 }

  validates :period, presence: true, format: { with: /\A\d{4}-(0[1-9]|1[0-2])\z/ }
  validates :source, presence: true
end
