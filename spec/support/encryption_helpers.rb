# spec/support/encryption_helpers.rb
module EncryptionHelpers
  def with_encryption
    original_config = ActiveRecord::Encryption.config.dup
    ActiveRecord::Encryption.configure do |config|
      config.primary_key = Rails.application.credentials.active_record_encryption[:primary_key]
      config.deterministic_key = Rails.application.credentials.active_record_encryption[:deterministic_key]
      config.key_derivation_salt = Rails.application.credentials.active_record_encryption[:key_derivation_salt]
    end
    yield
  ensure
    ActiveRecord::Encryption.config = original_config
  end

  def self.setup_encryption
    # Load test encryption keys from credentials
    encryption_config = Rails.application.credentials.active_record_encryption
    ActiveRecord::Encryption.configure do |config|
      config.primary_key = encryption_config[:primary_key]
      config.deterministic_key = encryption_config[:deterministic_key]
      config.key_derivation_salt = encryption_config[:key_derivation_salt]
    end
  end
end
