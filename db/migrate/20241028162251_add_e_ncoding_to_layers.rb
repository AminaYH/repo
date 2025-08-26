# frozen_string_literal: true

class AddENcodingToLayers < ActiveRecord::Migration[7.1]
  def change
    add_column :layers, :encoding, :string
  end
end
