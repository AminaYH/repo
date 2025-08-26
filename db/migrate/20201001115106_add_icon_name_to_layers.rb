# frozen_string_literal: true

class AddIconNameToLayers < ActiveRecord::Migration[6.0]
  def change
    add_column :layers, :icon_name, :string
  end
end
