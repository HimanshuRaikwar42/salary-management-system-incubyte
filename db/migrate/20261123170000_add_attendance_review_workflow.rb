class AddAttendanceReviewWorkflow < ActiveRecord::Migration[8.1]
  def change
    change_table :attendance_records, bulk: true do |table|
      table.integer :status, null: false, default: 1
      table.integer :submitted_by_id
      table.integer :reviewed_by_id
      table.datetime :reviewed_at
      table.text :review_notes
    end

    add_index :attendance_records, [ :organization_id, :period, :status ], name: "index_attendance_records_for_review"
  end
end
