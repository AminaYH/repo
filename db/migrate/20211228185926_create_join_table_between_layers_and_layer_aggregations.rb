# frozen_string_literal: true

class CreateJoinTableBetweenLayersAndLayerAggregations < ActiveRecord::Migration[6.0]
  def change
    create_table :layer_aggregations_layers do |t|
      t.references :layer, null: false, foreign_key: true
      t.references :layer_aggregation, null: false, foreign_key: true
    end
  end
end
