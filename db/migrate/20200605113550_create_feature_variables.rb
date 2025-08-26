# frozen_string_literal: true

class CreateFeatureVariables < ActiveRecord::Migration[6.0]
  def change
    create_table :feature_variables do |t|
      t.string :name, null: false
      t.references :layer, null: false, foreign_key: true

      t.timestamps
    end
  end
end
