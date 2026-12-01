class CreateEmployees < ActiveRecord::Migration[8.1]
  def change
    create_table :employees do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :employee_number
      t.string :first_name
      t.string :last_name
      t.string :email
      t.integer :employment_status, null: false, default: 0
      t.date :joining_date
      t.date :confirmation_date
      t.date :separation_date
      t.references :manager, null: true, foreign_key: { to_table: :employees }

      t.index [ :organization_id, :employee_number ], unique: true

      t.timestamps
    end
  end
end
