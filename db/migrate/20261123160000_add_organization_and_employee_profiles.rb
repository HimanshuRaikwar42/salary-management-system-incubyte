class AddOrganizationAndEmployeeProfiles < ActiveRecord::Migration[8.1]
  def change
    add_column :organizations, :address_line1, :string
    add_column :organizations, :address_line2, :string
    add_column :organizations, :city, :string
    add_column :organizations, :state, :string
    add_column :organizations, :postal_code, :string
    add_column :organizations, :phone, :string
    add_column :organizations, :email, :string
    add_column :organizations, :website, :string

    add_column :employees, :country_code, :string
    add_column :employees, :phone, :string
    add_column :employees, :date_of_birth, :date
    add_column :employees, :gender, :string
    add_column :employees, :department, :string
    add_column :employees, :designation, :string
    add_column :employees, :employment_type, :string
    add_column :employees, :work_location, :string
    add_column :employees, :address_line1, :string
    add_column :employees, :address_line2, :string
    add_column :employees, :city, :string
    add_column :employees, :state, :string
    add_column :employees, :postal_code, :string

    add_index :statutory_policies, [ :organization_id, :country_code, :status, :effective_from ],
              name: "index_statutory_policies_on_org_country_status_date"
    add_column :payslips, :employee_snapshot, :text
    add_column :payslips, :organization_snapshot, :text

    reversible do |direction|
      direction.up do
        execute <<~SQL
          UPDATE employees
          SET country_code = (
            SELECT organizations.country_code
            FROM organizations
            WHERE organizations.id = employees.organization_id
          )
        SQL
      end
    end
  end
end
