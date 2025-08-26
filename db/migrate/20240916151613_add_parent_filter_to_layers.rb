# frozen_string_literal: true

class AddParentFilterToLayers < ActiveRecord::Migration[7.1]
  def change
    add_column :layers, :parent_filter, :string
  end
end
