# frozen_string_literal: true

class Add < ActiveRecord::Migration[6.0]
  def change
    add_column :layers, :feature_type, :string
  end
end
