# frozen_string_literal: true

class CreateActionPlan < ActiveRecord::Migration[6.0]
  def change
    create_table :action_plans do |t|
      t.references :action_plan_type, null: false, foreign_key: true

      t.string :name
      t.string :feature_type
      t.timestamps
    end
  end
end
