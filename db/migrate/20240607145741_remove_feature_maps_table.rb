# frozen_string_literal: true

class RemoveFeatureMapsTable < ActiveRecord::Migration[7.1]
  def change
    drop_table :feature_maps do |t|
      t.string "attribute_name"
      t.string "comparator"
      t.string "attribute_value"
      t.datetime "created_at", null: false
      t.datetime "updated_at", null: false
      t.string "filterable_type"
      t.bigint "filterable_id"
      t.index %w[filterable_type filterable_id], name: "index_feature_maps_on_filterable_type_and_filterable_id"
    end
  end
end
