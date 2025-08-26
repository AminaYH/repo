# frozen_string_literal: true

class AddProgressToLayers < ActiveRecord::Migration[7.1]
  def change
    add_column :layers, :import_progress, :float
  end
end
