# frozen_string_literal: true

class AddSqlTableToLayers < ActiveRecord::Migration[6.0]
  def change
    add_column :layers, :sql_table, :string
  end
end
