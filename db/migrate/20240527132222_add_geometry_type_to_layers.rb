# frozen_string_literal: true

class AddGeometryTypeToLayers < ActiveRecord::Migration[7.1]
  def change
    add_column :layers, :geometry_type, :string
  end
end
