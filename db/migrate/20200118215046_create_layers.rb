# frozen_string_literal: true

class CreateLayers < ActiveRecord::Migration[6.0]
  def change
    create_table :layers do |t|
      t.string :name
      t.string :type
      t.string :url
      t.string :projection
      t.string :locale, default: "LATIN1"
      t.string :format, default: "image/png"
      t.string :version, default: "1.1.1"
      t.boolean :tiled, default: true
      t.integer :z_index, default: 1
      t.boolean :is_visible_by_default, default: true
      t.text :layers
      t.text :attributions
      t.float :opacity_by_default, default: 1.0
    end
  end
end
