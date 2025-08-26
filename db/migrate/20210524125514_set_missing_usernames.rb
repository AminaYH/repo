# frozen_string_literal: true

class SetMissingUsernames < ActiveRecord::Migration[6.0]
  def change
    User.where(username: nil).all.find_each do |user|
      username, _domain = user.email.split "@"
      user.update username: username
    end
  end
end
