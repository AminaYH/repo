# frozen_string_literal: true

class CreateActionPlansVariableForecastJoinTable < ActiveRecord::Migration[6.0]
  def change
    create_join_table :action_plans, :variable_forecasts
  end
end
