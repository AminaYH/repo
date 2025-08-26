# frozen_string_literal: true

class CreateAssets < ActiveRecord::Migration[7.1]
  def change
    create_table :assets do |t|
      t.references :organisation, null: false, foreign_key: true
      t.string :asset_type
      t.string :identifier
      t.interval :time_efficient
      t.jsonb :hazard_limitation

      t.timestamps
    end
  end
end
