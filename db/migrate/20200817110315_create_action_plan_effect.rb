# frozen_string_literal: true

class CreateActionPlanEffect < ActiveRecord::Migration[6.0]
  def change
    create_table :action_plan_effects do |t|
      t.references :action_plan, null: false, foreign_key: true

      t.string :attribute_name
      t.integer :delay
      t.integer :effect_duration

      t.timestamps
    end
  end
end
