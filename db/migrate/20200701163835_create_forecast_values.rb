# frozen_string_literal: true

class CreateForecastValues < ActiveRecord::Migration[6.0]
  def change
    create_table :forecast_values do |t|
      t.float :value, null: false
      t.datetime :occurs_at, null: false
      t.references :feature, polymorphic: true, null: false
      t.string :attribute_name, null: false
      t.references :forecast_bulletin, null: false, foreign_key: true
      t.integer :time_interval, null: false
      t.timestamps
    end
  end
end
