# frozen_string_literal: true

class AddLocationToAssets < ActiveRecord::Migration[7.1]
  def change
    add_reference :assets, :location, polymorphic: true, null: true
  end
end
