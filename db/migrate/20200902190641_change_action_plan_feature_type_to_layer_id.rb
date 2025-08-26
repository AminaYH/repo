# frozen_string_literal: true

class ChangeActionPlanFeatureTypeToLayerId < ActiveRecord::Migration[6.0]
  def change
    remove_column :action_plans, :feature_type, :string, null: false, default: ""
    add_reference :action_plans, :layer, index: true, foreign_key: {to_table: :layers}
  end
end
