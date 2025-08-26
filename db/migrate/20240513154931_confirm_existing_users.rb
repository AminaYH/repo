# frozen_string_literal: true

class ConfirmExistingUsers < ActiveRecord::Migration[7.1]
  def change
    User.find_each { |model| model.update_columns confirmed_at: Time.zone.now }
  end
end
