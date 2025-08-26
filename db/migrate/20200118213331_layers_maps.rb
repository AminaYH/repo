# frozen_string_literal: true

class LayersMaps < ActiveRecord::Migration[6.0]
  def change
    create_table :layers_maps do |t|
      t.references :layer, index: true
      t.references :map, index: true

      t.timestamps
    end
  end
end
