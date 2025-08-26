# frozen_string_literal: true

class AddReferenceToLayerTypeToLayers < ActiveRecord::Migration[6.0]
  def change
    add_reference :layers, :layer_type, index: true
  end
end
