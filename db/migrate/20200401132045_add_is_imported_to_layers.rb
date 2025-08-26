# frozen_string_literal: true

class AddIsImportedToLayers < ActiveRecord::Migration[6.0]
  def change
    add_column :layers, :is_imported, :boolean, default: false
  end
end
