class CreateSalaryStructures < ActiveRecord::Migration[8.1]
  def change
    create_table :salary_structures do |t|
      t.references :employee, null: false, foreign_key: true
      t.references :organization, null: false, foreign_key: true
      t.integer :status, null: false, default: 0
      t.date :effective_from
      t.date :effective_to
      t.date :appraisal_date
      t.date :next_appraisal_date
      t.integer :notice_period
      t.boolean :service_agreement
      t.integer :ctc_minor, limit: 8
      t.string :currency
      t.integer :basic_minor, limit: 8
      t.integer :hra_minor, limit: 8
      t.text :appraisal_note
      t.datetime :approved_at
      t.references :approved_by, null: true, foreign_key: { to_table: :employees }

      t.index [ :employee_id, :effective_from ]

      t.timestamps
    end
  end
end
