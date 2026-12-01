class CreatePayrollItems < ActiveRecord::Migration[8.1]
  def change
    create_table :payroll_items do |t|
      t.references :payroll_run, null: false, foreign_key: true
      t.references :employee, null: false, foreign_key: true
      t.references :salary_structure, null: true, foreign_key: true
      t.integer :status, null: false, default: 0
      t.integer :period_days, null: false, default: 0
      t.integer :payable_days, null: false, default: 0
      t.decimal :lop_days, precision: 8, scale: 2, null: false, default: 0
      t.decimal :compoff_days, precision: 8, scale: 2, null: false, default: 0
      t.integer :gross_minor, limit: 8, null: false, default: 0
      t.integer :deductions_minor, limit: 8, null: false, default: 0
      t.integer :employer_cost_minor, limit: 8, null: false, default: 0
      t.integer :net_minor, limit: 8, null: false, default: 0
      t.string :currency, null: false, default: "USD"
      t.text :calculation_trace

      t.timestamps
    end
    add_index :payroll_items, [ :payroll_run_id, :employee_id ], unique: true
  end
end
