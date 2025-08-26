# frozen_string_literal: true

class AddPaintToLayers < ActiveRecord::Migration[7.1]
  def change
    add_column :layers, :paint, :json
  end
end
