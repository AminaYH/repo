# frozen_string_literal: true

class RemoveLayersType < ActiveRecord::Migration[6.0]
  def change
    remove_column :layers, :type
  end
end
