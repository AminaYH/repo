# frozen_string_literal: true

class AddDefaultMapToUsers < ActiveRecord::Migration[7.1]
  def change
    add_reference :users, :default_map, null: true
    add_foreign_key :users, :maps, column: :default_map_id
  end
end
