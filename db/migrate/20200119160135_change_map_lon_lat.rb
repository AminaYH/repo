# frozen_string_literal: true

class ChangeMapLonLat < ActiveRecord::Migration[6.0]
  def up
    rename_column :maps, :center_latitude, :latitude
    rename_column :maps, :center_longitude, :longitude
    change_column :maps, :longitude, :float, default: 2.34
    change_column :maps, :latitude, :float, default: 48.85
  end
end
