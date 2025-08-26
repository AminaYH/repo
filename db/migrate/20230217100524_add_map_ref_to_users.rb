# frozen_string_literal: true

class AddMapRefToUsers < ActiveRecord::Migration[6.0]
  def change
    add_reference :users, :map, foreign_key: true, null: true
  end
end
