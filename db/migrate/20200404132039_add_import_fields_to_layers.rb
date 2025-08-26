# frozen_string_literal: true

class AddImportFieldsToLayers < ActiveRecord::Migration[6.0]
  def change
    add_column :layers, :filename, :string
    add_column :layers, :schema, :string
    add_column :layers, :sql_view, :text
  end
end
