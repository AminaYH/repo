# frozen_string_literal: true

class AddIntervalTypeToForecastableModels < ActiveRecord::Migration[6.0]
  def change
    add_column :forecastable_models, :interval_type, :string, null: false, default: "hours"
  end
end
