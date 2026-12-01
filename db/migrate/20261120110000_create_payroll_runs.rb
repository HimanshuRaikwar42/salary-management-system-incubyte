class CreatePayrollRuns < ActiveRecord::Migration[8.1]
  def change
    create_table :payroll_runs do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :period, null: false
      t.integer :run_type, null: false, default: 0
      t.integer :status, null: false, default: 0
      t.integer :headcount, null: false, default: 0
      t.integer :gross_minor, limit: 8, null: false, default: 0
      t.integer :deductions_minor, limit: 8, null: false, default: 0
      t.integer :employer_cost_minor, limit: 8, null: false, default: 0
      t.integer :net_minor, limit: 8, null: false, default: 0
      t.references :created_by, null: true, foreign_key: { to_table: :employees }
      t.references :approved_by, null: true, foreign_key: { to_table: :employees }
      t.datetime :locked_at

      t.timestamps
    end
    add_index :payroll_runs, [ :organization_id, :period, :run_type ], unique: true
  end
end
