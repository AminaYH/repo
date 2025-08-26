# frozen_string_literal: true

class CreateForecastableModelEntries < ActiveRecord::Migration[6.0]
  def change
    create_table :forecastable_model_entries do |t|
      t.string :name, null: false
      t.references :forecastable_model, null: false, foreign_key: true
      t.timestamps
    end
  end
end
