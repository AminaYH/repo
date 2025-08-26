# frozen_string_literal: true

class CreateLayerSources < ActiveRecord::Migration[6.0]
  def change
    create_table :layer_sources do |t|
      t.string :name
      t.json :fields

      t.timestamps
    end
  end
end
