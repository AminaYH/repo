# frozen_string_literal: true

class CreateMaps < ActiveRecord::Migration[5.2]
  def change
    create_table :maps do |t|
      t.string :name, null: false
      t.decimal :center_longitude, precision: 10, scale: 6, null: false, default: 2.34
      t.decimal :center_latitude, precision: 10, scale: 6, null: false, default: 48.85
      t.integer :default_zoom, default: 15

      t.timestamps
    end
  end
end
