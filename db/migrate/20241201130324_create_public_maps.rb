# frozen_string_literal: true

class CreatePublicMaps < ActiveRecord::Migration[7.1]
  def change
    create_table :public_maps do |t|
      t.uuid :uuid, default: "uuid_generate_v4()", null: false
      t.boolean :enabled, default: true
      t.float :lat, null: false
      t.float :lon, null: false
      t.float :zoom, null: false
      t.float :height
      t.float :width
      t.string :background
      t.text :js
      t.text :css
      t.jsonb :style
      t.jsonb :layers
      t.references :map, null: false, foreign_key: true

      t.timestamps
    end

    add_index :public_maps, :uuid, unique: true
  end
end
