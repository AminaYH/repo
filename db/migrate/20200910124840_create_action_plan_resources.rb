# frozen_string_literal: true

class CreateActionPlanResources < ActiveRecord::Migration[6.0]
  def change
    create_table :action_plan_resources do |t|
      t.string :name
      t.string :resource_type, null: false
      t.integer :quantity, null: false, default: 0
      t.references :action_plan, null: false

      t.timestamps
    end
  end
end
