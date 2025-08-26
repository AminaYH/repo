# frozen_string_literal: true

class CreateFeatureMaps < ActiveRecord::Migration[6.0]
  def change
    create_table :feature_maps do |t|
      t.references :action_plan, null: false, foreign_key: true
      t.string :attribute_name
      t.string :comparator
      t.string :attribute_value

      t.timestamps
    end
  end
end
