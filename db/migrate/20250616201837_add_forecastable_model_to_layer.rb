class AddForecastableModelToLayer < ActiveRecord::Migration[7.2]
  def change
    add_reference :layers, :forecastable_model, null: true, foreign_key: true
  end
end
