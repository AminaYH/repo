# frozen_string_literal: true

class RemoveResourceTypeFromActionPlanResources < ActiveRecord::Migration[6.0]
  def change
    remove_column :action_plan_resources, :resource_type, :string, null: false
  end
end
