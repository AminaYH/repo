# frozen_string_literal: true

class CreateLayerStyles < ActiveRecord::Migration[6.0]
  def change
    create_table :layer_styles do |t|
      t.jsonb :used_attributes
      t.references :layer, null: false, foreign_key: true
      t.jsonb :rules

      t.timestamps
    end
  end
end
