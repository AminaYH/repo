# frozen_string_literal: true

class CreateFeatureThreats < ActiveRecord::Migration[7.1]
  def change
    create_table :feature_threats do |t|
      t.references :feature, polymorphic: true, null: false
      t.float :reparation_cost
      t.interval :time_for_repair
      t.integer :image_impact
      t.jsonb :impact

      t.timestamps
    end
  end
end
