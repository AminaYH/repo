# frozen_string_literal: true

class CreateRoles < ActiveRecord::Migration[6.0]
  def up
    Role.create! name: "admin"
    Role.create! name: "user"
  end

  def down
    Role.where(name: "admin").map(&:destroy)
    Role.where(name: "user").map(&:destroy)
  end
end
