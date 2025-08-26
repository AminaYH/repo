# frozen_string_literal: true

class CreateFeaturePublicDisplays < ActiveRecord::Migration[6.0]
  def change
    create_table :feature_public_displays do |t|
      t.references :layer, null: false, polymorphic: true, index: %i[layer_id layer_type]
      t.string :attribute_name, null: false
      t.jsonb :column_name, null: false
      t.string :public_name, null: false
      t.integer :position, null: false
      t.jsonb :include_path, default: [], null: false

      t.timestamps
    end
  end
end
