# frozen_string_literal: true

class AddVariableNameToForecastableModel < ActiveRecord::Migration[7.1]
  def change
    add_column :forecastable_models, :variable_name, :string, default: "Hauteur d'eau"
  end
end
