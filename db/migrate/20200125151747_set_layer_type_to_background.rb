# frozen_string_literal: true

class SetLayerTypeToBackground < ActiveRecord::Migration[6.0]
  def change
    background_type = LayerType.find_by name: "background"
    Layer.all.find_each { |layer| layer.update! layer_type_id: background_type.id }
  end
end
