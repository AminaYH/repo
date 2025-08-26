# frozen_string_literal: true

class AddGrouppedInToLayer < ActiveRecord::Migration[7.1]
  def change
    add_column :layers, :groupped_in, :string
  end
end
