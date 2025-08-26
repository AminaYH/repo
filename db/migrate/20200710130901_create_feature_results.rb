# frozen_string_literal: true

class CreateFeatureResults < ActiveRecord::Migration[6.0]
  def change
    create_table :feature_results do |t|
      t.references :feature, null: false, polymorphic: true
      t.boolean :is_functional, null: false
      t.datetime :value_at, null: false
      t.references :estimated_by, null: false, polymorphic: true

      t.timestamps
    end
  end
end
