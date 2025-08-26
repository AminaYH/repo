# frozen_string_literal: true

class AddApiTokenToUser < ActiveRecord::Migration[6.0]
  def change
    add_column :users, :api_token, :string, null: true
  end
end
