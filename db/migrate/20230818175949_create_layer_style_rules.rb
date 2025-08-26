# frozen_string_literal: true

class CreateLayerStyleRules < ActiveRecord::Migration[7.0]
  def change
    create_table :layer_style_rules do |t|
      t.string :name, null: false
      t.references :layer_style, null: false, foreign_key: true
      t.jsonb :style, null: true, default: {}
      t.jsonb :filters, null: true, default: []
      t.jsonb :symbolizer_args, null: true, default: []
      t.jsonb :time_field, null: true, default: {}

      t.timestamps
    end
  end
end
