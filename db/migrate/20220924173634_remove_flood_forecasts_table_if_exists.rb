# frozen_string_literal: true

class RemoveFloodForecastsTableIfExists < ActiveRecord::Migration[6.0]
  def change
    drop_table :flood_forecasts, if_exists: true
  end
end
