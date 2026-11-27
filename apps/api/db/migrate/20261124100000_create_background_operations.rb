class CreateBackgroundOperations < ActiveRecord::Migration[8.1]
  def change
    create_table :background_operations do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :actor, foreign_key: { to_table: :users }
      t.string :operation_type, null: false
      t.integer :status, null: false, default: 0
      t.string :resource_type
      t.bigint :resource_id
      t.text :payload
      t.text :error_message
      t.datetime :started_at
      t.datetime :completed_at
      t.timestamps
    end
    add_column :payroll_runs, :processing, :boolean, null: false, default: false

    add_index :background_operations, [ :organization_id, :created_at ]
    add_index :background_operations, [ :resource_type, :resource_id ]
  end
end
