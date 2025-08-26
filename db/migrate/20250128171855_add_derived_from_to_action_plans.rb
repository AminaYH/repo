# frozen_string_literal: true

class AddDerivedFromToActionPlans < ActiveRecord::Migration[7.2]
  def change
    add_reference :action_plans, :derived_from, null: true, foreign_key: {to_table: "action_plans"}
  end
end
