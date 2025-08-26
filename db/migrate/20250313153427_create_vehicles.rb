# frozen_string_literal: true

class CreateVehicles < ActiveRecord::Migration[7.2]
  def change
    create_table :vehicles do |t|
      t.references :location, polymorphic: true, null: true
      t.string :name
      t.string :fuel
      t.integer :range
      t.integer :passengers
      t.string :license_required
      t.jsonb :hazard_limitation
      t.string :plate_number
      t.text :comment
      t.references :organisation, null: false, foreign_key: true

      t.timestamps
    end
  end
end
