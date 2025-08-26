# frozen_string_literal: true

class AddForecastableModelToForecastAlternatives < ActiveRecord::Migration[6.0]
  def change
    add_reference :forecast_alternatives, :forecastable_model, null: false, foreign_key: true
  end
end
