secret_key_base = Rails.application.secret_key_base

Rails.application.config.active_record.encryption.primary_key =
  ENV.fetch("ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY", secret_key_base)
Rails.application.config.active_record.encryption.deterministic_key =
  ENV.fetch("ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY", secret_key_base)
Rails.application.config.active_record.encryption.key_derivation_salt =
  ENV.fetch("ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT", "payroll-platform-active-record-encryption")
