class AddPayslipPdfRendererVersion < ActiveRecord::Migration[8.1]
  def change
    add_column :payslips, :pdf_renderer_version, :integer, null: false, default: 0
  end
end
