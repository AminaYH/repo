# frozen_string_literal: true

class CreateForecastAlternatives < ActiveRecord::Migration[6.0]
  def change
    create_table :forecast_alternatives do |t|
      t.references :variable_forecast
      t.string :name
      t.index %i[name variable_forecast_id], unique: true
      t.timestamps
    end
  end
end
