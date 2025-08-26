# frozen_string_literal: true

class AddLayerSourceIdToLayers < ActiveRecord::Migration[6.0]
  def change
    add_reference :layers, :layer_source, index: true
  end
end
