# frozen_string_literal: true

class AddPositionToActions < ActiveRecord::Migration[7.1]
  def change
    add_column :actions, :position, :integer
  end
end
