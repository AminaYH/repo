# frozen_string_literal: true

class AddGroupOptionsToLayers < ActiveRecord::Migration[6.0]
  def change
    add_column :layers, :group_options, :jsonb
  end
end
