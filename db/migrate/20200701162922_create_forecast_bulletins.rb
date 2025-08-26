# frozen_string_literal: true

class CreateForecastBulletins < ActiveRecord::Migration[6.0]
  def change
    create_table :forecast_bulletins do |t|
      t.string :name
      t.datetime :issued_at, null: false

      t.timestamps
    end
  end
end
