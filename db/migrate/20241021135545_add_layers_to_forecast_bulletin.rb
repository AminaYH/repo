# frozen_string_literal: true

class AddLayersToForecastBulletin < ActiveRecord::Migration[7.1]
  def change
    add_column :forecast_bulletins, :layers, :jsonb
  end
end
