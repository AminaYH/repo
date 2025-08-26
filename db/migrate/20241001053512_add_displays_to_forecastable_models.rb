# frozen_string_literal: true

class AddDisplaysToForecastableModels < ActiveRecord::Migration[7.1]
  def change
    add_column :forecastable_models, :display_intervals, :jsonb
    add_column :forecastable_models, :layer_paint, :jsonb
  end
end
