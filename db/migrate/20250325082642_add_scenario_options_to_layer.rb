# frozen_string_literal: true

class AddScenarioOptionsToLayer < ActiveRecord::Migration[7.2]
  def change
    add_reference :layers, :reference, polymorphic: true
    add_column :layers, :reference_level, :float
  end
end
