# frozen_string_literal: true

class DropGaugingStation < ActiveRecord::Migration[6.0]
  def change
    drop_table :gauging_stations, if_exists: true
  end
end
