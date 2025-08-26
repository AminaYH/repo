# frozen_string_literal: true

class AddCrisisCellsToActions < ActiveRecord::Migration[7.2]
  def change
    add_column :actions, :crisis_cells, :jsonb
  end
end
