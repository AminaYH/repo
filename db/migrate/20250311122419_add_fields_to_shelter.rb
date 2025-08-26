# frozen_string_literal: true

class AddFieldsToShelter < ActiveRecord::Migration[7.2]
  def change
    add_column :shelters, :accommodation_capacity, :integer
    add_column :shelters, :meal_capacity, :integer
    add_column :shelters, :accommodation_filling, :integer
    add_column :shelters, :meal_filling, :integer
    add_column :shelters, :water_reserve, :interval
    add_column :shelters, :food_reserve, :interval
    add_column :shelters, :facilities, :jsonb, default: []
    add_column :shelters, :services, :jsonb, default: []
    add_reference :shelters, :contact, null: true, foreign_key: true
  end
end
