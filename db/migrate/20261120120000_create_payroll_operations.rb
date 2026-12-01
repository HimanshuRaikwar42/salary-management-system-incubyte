class CreatePayrollOperations < ActiveRecord::Migration[8.1]
  def change
    add_column :payroll_runs, :submitted_at, :datetime
    add_column :payroll_runs, :submitted_by_id, :integer
    add_index :payroll_runs, :submitted_by_id

    add_column :salary_profiles, :bank_name, :string
    add_column :salary_profiles, :branch_name, :string
    change_column :payroll_items, :payable_days, :decimal, precision: 8, scale: 2, default: 0, null: false

    create_table :statutory_policies do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :name, null: false
      t.string :country_code, null: false
      t.date :effective_from, null: false
      t.date :effective_to
      t.integer :status, default: 0, null: false
      t.boolean :pf_enabled, default: true, null: false
      t.decimal :pf_employee_rate, precision: 8, scale: 4, default: "12.0", null: false
      t.decimal :pf_employer_rate, precision: 8, scale: 4, default: "12.0", null: false
      t.integer :pf_wage_ceiling_minor, limit: 8, default: 1_500_000, null: false
      t.boolean :esic_enabled, default: false, null: false
      t.decimal :esic_employee_rate, precision: 8, scale: 4, default: "0.75", null: false
      t.decimal :esic_employer_rate, precision: 8, scale: 4, default: "3.25", null: false
      t.integer :esic_wage_ceiling_minor, limit: 8, default: 2_100_000, null: false
      t.boolean :pt_enabled, default: false, null: false
      t.integer :pt_amount_minor, limit: 8, default: 0, null: false
      t.integer :pt_threshold_minor, limit: 8, default: 0, null: false
      t.boolean :tds_enabled, default: false, null: false
      t.decimal :tds_rate, precision: 8, scale: 4, default: "0.0", null: false
      t.text :notes
      t.timestamps
    end
    add_index :statutory_policies, [ :organization_id, :effective_from ]

    create_table :audit_events do |t|
      t.references :organization, foreign_key: true
      t.references :actor, foreign_key: { to_table: :users }
      t.string :action, null: false
      t.string :subject_type
      t.integer :subject_id
      t.text :metadata
      t.string :ip_address
      t.timestamps
    end
    add_index :audit_events, [ :organization_id, :created_at ]
    add_index :audit_events, [ :subject_type, :subject_id ]
    add_index :audit_events, :action

    create_table :payslips do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :payroll_item, null: false, foreign_key: true, index: { unique: true }
      t.references :employee, null: false, foreign_key: true
      t.string :period, null: false
      t.integer :gross_minor, limit: 8, default: 0, null: false
      t.integer :deductions_minor, limit: 8, default: 0, null: false
      t.integer :net_minor, limit: 8, default: 0, null: false
      t.string :currency, default: "USD", null: false
      t.string :checksum
      t.binary :pdf_data
      t.datetime :generated_at
      t.timestamps
    end
    add_index :payslips, [ :organization_id, :period ]

    create_table :payment_batches do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :payroll_run, null: false, foreign_key: true
      t.integer :status, default: 0, null: false
      t.string :bank_format, default: "neft_csv", null: false
      t.integer :item_count, default: 0, null: false
      t.integer :payable_count, default: 0, null: false
      t.integer :total_minor, limit: 8, default: 0, null: false
      t.string :currency, default: "USD", null: false
      t.text :export_csv
      t.datetime :exported_at
      t.integer :created_by_id
      t.timestamps
    end
    add_index :payment_batches, :created_by_id

    create_table :payment_batch_items do |t|
      t.references :payment_batch, null: false, foreign_key: true
      t.references :payroll_item, null: false, foreign_key: true
      t.references :employee, null: false, foreign_key: true
      t.integer :amount_minor, limit: 8, default: 0, null: false
      t.string :account_name
      t.string :account_number_masked
      t.string :account_number
      t.string :ifsc
      t.integer :status, default: 0, null: false
      t.string :failure_reason
      t.timestamps
    end

    create_table :attendance_imports do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :period, null: false
      t.string :source, default: "manual", null: false
      t.integer :status, default: 0, null: false
      t.integer :record_count, default: 0, null: false
      t.integer :error_count, default: 0, null: false
      t.text :notes
      t.integer :created_by_id
      t.timestamps
    end
    add_index :attendance_imports, [ :organization_id, :period ]

    create_table :attendance_records do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :employee, null: false, foreign_key: true
      t.references :attendance_import, foreign_key: true
      t.string :period, null: false
      t.decimal :present_days, precision: 8, scale: 2, default: "0.0", null: false
      t.decimal :lop_days, precision: 8, scale: 2, default: "0.0", null: false
      t.decimal :compoff_days, precision: 8, scale: 2, default: "0.0", null: false
      t.string :source, default: "manual", null: false
      t.string :external_id
      t.timestamps
    end
    add_index :attendance_records, [ :employee_id, :period ], unique: true
  end
end
