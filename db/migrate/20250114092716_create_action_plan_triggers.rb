# frozen_string_literal: true

class CreateActionPlanTriggers < ActiveRecord::Migration[7.2]
  def change
    create_table :action_plan_triggers do |t|
      t.references :action_plan, null: false, foreign_key: true
      t.references :layer, null: false, foreign_key: true

      t.timestamps
    end
  end
end
