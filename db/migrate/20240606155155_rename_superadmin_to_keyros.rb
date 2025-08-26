# frozen_string_literal: true

class RenameSuperadminToKeyros < ActiveRecord::Migration[7.1]
  def up
    User.where(username: "superadmin").update_all(username: "keyros")
  end

  def down
    User.where(username: "keyros").update_all(username: "superadmin")
  end
end
