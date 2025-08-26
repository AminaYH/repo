# frozen_string_literal: true

class CreateResultRegisterings < ActiveRecord::Migration[6.0]
  def change
    create_table :result_registerings do |t|
      t.references :forecast_bulletin, null: false, foreign_key: true
      t.references :layer_feature_evaluator, null: false, foreign_key: true
      t.datetime :started_at
      t.datetime :completed_at
      t.string :status, default: "pending"
      t.integer :elapsed_time

      t.timestamps
    end
  end
end
