class EncryptBankAccountNumbers < ActiveRecord::Migration[8.1]
  def up
    encrypt_column_values(:salary_profiles, :encrypted_account_number)
    encrypt_column_values(:payment_batch_items, :account_number)
    execute "UPDATE payment_batches SET export_csv = NULL"
  end

  def down
    raise ActiveRecord::IrreversibleMigration, "Bank account data must remain encrypted"
  end

  private

  def encrypt_column_values(table, column)
    values = select_all(<<~SQL)
      SELECT id, #{column} AS value
      FROM #{table}
      WHERE #{column} IS NOT NULL AND #{column} != ''
    SQL
    values.each do |row|
      encrypted = ActiveRecord::Encryption.encryptor.encrypt(row.fetch("value"))
      execute <<~SQL
        UPDATE #{table}
        SET #{column} = #{connection.quote(encrypted)}
        WHERE id = #{Integer(row.fetch("id"))}
      SQL
    end
  end
end
