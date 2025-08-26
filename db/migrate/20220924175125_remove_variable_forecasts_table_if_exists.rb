# frozen_string_literal: true

class RemoveVariableForecastsTableIfExists < ActiveRecord::Migration[6.0]
  def change
    drop_table :variable_forecasts, if_exists: true
    drop_table :action_plans_variable_forecasts, if_exists: true
    # remove_index :forecast_alternatives, name: 'index_forecast_alternatives_on_name_and_variable_forecast_id', column: %i[name variable_forecast_id]
    # remove_index :forecast_alternatives, name: 'index_forecast_alternatives_on_variable_forecast_id', column: :variable_forecast_id
    remove_column :forecast_alternatives,
                  :variable_forecast_id,
                  :bigint,
                  if_exists: true,
                  comment: "Variable forecast",
                  foreign_key: {to_table: "variable_forecasts"},
                  index: true,
                  null: true
  end
end
