# frozen_string_literal: true

class AddHumanReadableValueToForecastValues < ActiveRecord::Migration[6.0]
  def change
    add_column :forecast_values,
               :human_readable_value,
               :string,
               null: true,
               default: nil,
               after: :value,
               limit: 255,
               comment: "Human readable value for the forecast value"
  end
end
