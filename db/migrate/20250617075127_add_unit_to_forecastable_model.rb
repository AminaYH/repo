class AddUnitToForecastableModel < ActiveRecord::Migration[7.2]
  def change
    add_column :forecastable_models, :unit, :string
  end
end
