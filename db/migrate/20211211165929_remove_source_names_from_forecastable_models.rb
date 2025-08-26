# frozen_string_literal: true

class RemoveSourceNamesFromForecastableModels < ActiveRecord::Migration[6.0]
  def change
    remove_column :forecastable_models, :source_names
  end
end
