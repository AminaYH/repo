# frozen_string_literal: true

class CreateShelters < ActiveRecord::Migration[7.1]
  def change
    create_table :shelters do |t|
      t.references :organisation, null: false, foreign_key: true
      t.references :location, polymorphic: true, null: false
      t.interval :time_efficient
      t.jsonb :hazard_limitation
      t.integer :season_from_doy
      t.integer :season_to_doy
      t.text :comment

      t.timestamps
    end
  end
end
