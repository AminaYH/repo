# frozen_string_literal: true

class CreateSchema < ActiveRecord::Migration[5.2]
  SCHEMAS = ActiveRecord::Base.connection_db_config.configuration_hash[:schema_search_path].split ","
  def up
    SCHEMAS.each { |schema| execute "CREATE SCHEMA IF NOT EXISTS #{schema};" }
  end

  def down
    SCHEMAS.each do |schema|
      execute "DROP SCHEMA #{schema} CASCADE;" unless schema == "public"
    end
  end
end
