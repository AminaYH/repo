# frozen_string_literal: true

class CreateLayerActionPlans < ActiveRecord::Migration[7.2]
  def change
    create_table :layer_action_plans do |t|
      t.references :action_plan, null: false, foreign_key: true
      t.references :layer, null: true, foreign_key: true
      t.jsonb :filter

      t.timestamps
    end
  end
end
