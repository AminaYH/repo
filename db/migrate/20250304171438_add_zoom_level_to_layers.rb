# frozen_string_literal: true

class AddZoomLevelToLayers < ActiveRecord::Migration[7.2]
  def change
    add_column :layers, :zoom_level, :integer
  end
end
