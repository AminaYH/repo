# frozen_string_literal: true

class AddTimingsToActionPlans < ActiveRecord::Migration[7.1]
  def change
    add_column :action_plans, :validity_time, :interval
    add_column :action_plans, :cost_unit, :string
  end
end
