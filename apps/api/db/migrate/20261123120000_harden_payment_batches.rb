class HardenPaymentBatches < ActiveRecord::Migration[8.1]
  def change
    add_column :payment_batches, :paid_at, :datetime
    add_column :payment_batches, :paid_by_id, :integer
    add_column :payment_batches, :payment_reference, :string
    add_index :payment_batches, :paid_by_id
    remove_index :payment_batches, :payroll_run_id
    add_index :payment_batches, :payroll_run_id, unique: true
  end
end
