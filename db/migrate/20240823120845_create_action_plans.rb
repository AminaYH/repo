# frozen_string_literal: true

class CreateActionPlans < ActiveRecord::Migration[7.1]
  def change
    create_table :action_plans do |t|
      t.string :name
      t.text :comment
      t.float :cost
      t.integer :reputation_impact
      t.jsonb :hazard_limitation
      t.interval :implementation_time

      t.references :organisation, null: false, foreign_key: true

      t.timestamps
    end
  end
end
