# frozen_string_literal: true

class AddForecastLayerToForecastBulletins < ActiveRecord::Migration[7.1]
  def change
    add_column :forecast_bulletins, :forecast_layer, :string
  end
end
