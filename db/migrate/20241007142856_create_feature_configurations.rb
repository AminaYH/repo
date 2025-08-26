# frozen_string_literal: true

class CreateFeatureConfigurations < ActiveRecord::Migration[7.1]
  def change
    create_table :feature_configurations do |t|
      t.references :feature, polymorphic: true, null: false
      t.integer :criticality
      t.jsonb :hazard_limitation
      t.integer :affected_population
      t.jsonb :affected_population_attributes
      t.integer :repair_cost
      t.interval :repair_delay
      t.jsonb :organigram
      t.text :comments

      t.timestamps
    end
  end
end
