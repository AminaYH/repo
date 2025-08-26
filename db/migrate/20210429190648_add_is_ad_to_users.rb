# frozen_string_literal: true

class AddIsAdToUsers < ActiveRecord::Migration[6.0]
  def change
    add_column :users, :is_ad, :boolean, default: false, null: false
  end
end
