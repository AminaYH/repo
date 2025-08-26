# frozen_string_literal: true

class AddHabtmLayersMaps < ActiveRecord::Migration[6.0]
  def change
    create_table :layer_aggregations_maps do |t|
      t.references :map, null: false, foreign_key: true
      t.references :layer_aggregation, null: false, foreign_key: true
    end
  end
end
