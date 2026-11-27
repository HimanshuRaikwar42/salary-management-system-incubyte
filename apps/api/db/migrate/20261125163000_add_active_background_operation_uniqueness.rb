class AddActiveBackgroundOperationUniqueness < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_index :background_operations,
              [ :organization_id, :resource_type, :resource_id, :operation_type ],
              unique: true,
              where: "status IN (0, 1)",
              name: "idx_unique_active_background_operations"
  end
end
