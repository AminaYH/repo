# frozen_string_literal: true

class AddIsChildDefaultToLayerSources < ActiveRecord::Migration[7.1]
  def change
    add_column :layer_sources, :is_child_default, :boolean, default: false
  end
end
