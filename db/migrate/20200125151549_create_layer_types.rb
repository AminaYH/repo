# frozen_string_literal: true

class CreateLayerTypes < ActiveRecord::Migration[6.0]
  def change
    create_table :layer_types do |t|
      t.string :name

      t.timestamps
    end
  end
end
