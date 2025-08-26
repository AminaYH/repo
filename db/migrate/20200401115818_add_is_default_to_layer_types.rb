# frozen_string_literal: true

class AddIsDefaultToLayerTypes < ActiveRecord::Migration[6.0]
  def change
    add_column :layer_types, :is_default, :boolean, default: false
  end
end
