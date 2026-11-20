class CreateOrganizations < ActiveRecord::Migration[8.1]
  def change
    create_table :organizations do |t|
      t.string :name, null: false
      t.string :legal_name
      t.string :country_code
      t.string :default_currency
      t.string :timezone
      t.integer :status, null: false, default: 0

      t.index :name, unique: true

      t.timestamps
    end
  end
end
