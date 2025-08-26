# frozen_string_literal: true

class AddReferencesToOriginalLayerToLayers < ActiveRecord::Migration[6.0]
  def change
    add_reference :layers, :original_layer, null: true, foreign_key: {to_table: "layers"}, comment: "Original layer"
  end
end
