# frozen_string_literal: true

class CreateActionPlanTypes < ActiveRecord::Migration[6.0]
  def change
    create_table :action_plan_types do |t|
      t.string :name
      t.timestamps
    end
  end
end
