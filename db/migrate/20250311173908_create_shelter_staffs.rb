# frozen_string_literal: true

class CreateShelterStaffs < ActiveRecord::Migration[7.2]
  def change
    create_table :shelter_staffs do |t|
      t.references :shelter, null: false, foreign_key: true
      t.references :contact, null: false, foreign_key: true

      t.timestamps
    end
  end
end
