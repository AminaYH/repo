# frozen_string_literal: true

class CreateApiRole < ActiveRecord::Migration[6.0]
  def up
    Role.create! name: Role::API
  end

  def down
    Role.where(name: Role::API).map(&:destroy)
  end
end
