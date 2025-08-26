# frozen_string_literal: true

class AddUuidToLayerAggregations < ActiveRecord::Migration[6.0]
  def change
    add_column :layer_aggregations, :uuid, :uuid, default: "uuid_generate_v4()", null: false
  end
end
