# frozen_string_literal: true

def database_exists?
  ActiveRecord::Base.connection.exec_query "SELECT 1"
rescue ActiveRecord::NoDatabaseError,
       ActiveRecord::DatabaseConnectionError,
       PG::ConnectionBad,
       ActiveRecord::ConnectionNotEstablished

  false
else
  true
end

def load_feature_classes!
  # if File.basename($PROGRAM_NAME) == 'rails' && %w[c console server].include?(ARGV)
  if database_exists? && ActiveRecord::Base.connection.table_exists?(:layers)
    # Load dynamic classes at startup
    Layer.where.not(name: nil).all.find_each(&:feature_class)
  end
rescue PG::ConnectionBad
  Rails.logger.error "Database connection failed, retrying in 3 seconds"
  sleep 3
  retry
end
# end

Rails.application.config.after_initialize { load_feature_classes! }
