# frozen_string_literal: true

class AddStakesRelationToActionPlans < ActiveRecord::Migration[7.2]
  def change
    add_column :action_plans, :stakes_relation, :string, default: "apply_to"
  end
end
