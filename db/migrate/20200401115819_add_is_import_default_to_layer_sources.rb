# frozen_string_literal: true

class AddIsImportDefaultToLayerSources < ActiveRecord::Migration[6.0]
  def change
    add_column :layer_sources, :is_import_default, :boolean, default: false
  end
end
