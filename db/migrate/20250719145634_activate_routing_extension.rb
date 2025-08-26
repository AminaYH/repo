class ActivateRoutingExtension < ActiveRecord::Migration[7.2]
  def change
    execute "CREATE EXTENSION IF NOT EXISTS pgrouting WITH SCHEMA public;"
  end
end
