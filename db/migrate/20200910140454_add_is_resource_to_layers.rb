# frozen_string_literal: true

class AddIsResourceToLayers < ActiveRecord::Migration[6.0]
  def change
    add_column :layers, :is_resource, :boolean, default: false, null: false
  end
end
