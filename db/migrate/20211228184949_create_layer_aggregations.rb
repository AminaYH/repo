# frozen_string_literal: true

class CreateLayerAggregations < ActiveRecord::Migration[6.0]
  def change
    create_table :layer_aggregations do |t|
      t.string :name, null: false, comment: "Layer aggregation name"
      t.string :workspace, null: false, default: "topp", comment: "Geoserver workspace"
      t.string :title, null: false, comment: "Layer aggregation title"
      t.string :projections, null: false, comment: "Layer aggregation projections", default: "EPSG:4326"
      t.string :mode, null: false, comment: "Layer aggregation mode", default: "SINGLE"

      t.timestamps
    end
  end
end
