class CreateSalaryProfiles < ActiveRecord::Migration[8.1]
  def change
    create_table :salary_profiles do |t|
      t.references :employee, null: false, foreign_key: true
      t.integer :status, null: false, default: 0
      t.boolean :pf_applicable
      t.string :pf_number
      t.boolean :esic_applicable
      t.string :esic_number
      t.boolean :salary_account
      t.string :account_name
      t.string :encrypted_account_number
      t.string :ifsc
      t.string :account_phone
      t.datetime :verified_at
      t.references :verified_by, null: true, foreign_key: { to_table: :employees }

      t.index :employee_id, unique: true

      t.timestamps
    end
  end
end
