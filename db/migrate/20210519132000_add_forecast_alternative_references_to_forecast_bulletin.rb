# frozen_string_literal: true

class AddForecastAlternativeReferencesToForecastBulletin < ActiveRecord::Migration[6.0]
  def change
    add_reference :forecast_bulletins, :forecast_alternative, null: true, foreign_key: true
  end
end
