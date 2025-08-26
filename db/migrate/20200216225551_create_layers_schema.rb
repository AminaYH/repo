# frozen_string_literal: true

class CreateLayersSchema < ActiveRecord::Migration[6.0]
  def up
    execute "CREATE SCHEMA IF NOT EXISTS layers;"
    execute "CREATE EXTENSION IF NOT EXISTS postgis WITH SCHEMA public;"
  end

  def down
    execute "DROP SCHEMA layers;"
  end
end
