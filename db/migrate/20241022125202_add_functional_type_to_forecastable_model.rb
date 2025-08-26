# frozen_string_literal: true

class AddFunctionalTypeToForecastableModel < ActiveRecord::Migration[7.1]
  def change
    add_column :forecastable_models, :functional_type, :string, default: "map_day"
  end
end
