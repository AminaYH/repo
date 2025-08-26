# frozen_string_literal: true

class CreateForecastableModels < ActiveRecord::Migration[6.0]
  def change
    create_table :forecastable_models do |t|
      t.string :name, null: false
      t.string :class_name, null: false
      t.string :attribute_name, null: false
      t.string :type, null: false, default: "ForecastableModel::UserDefined"
      t.jsonb :source_names, array: true, default: [], null: false
      t.jsonb :time_intervals, array: true, default: [], null: false
      t.timestamps
    end
  end
end
