# frozen_string_literal: true

class CreateJoinTableMapsUsers < ActiveRecord::Migration[7.1]
  def up
    create_join_table :maps, :users do |t|
      t.index %i[map_id user_id]
      t.index %i[user_id map_id]
    end
    User.all.find_each do |user|
      if user.map_id?
        user.maps.push Map.find(user.map_id)
        user.save
      end
    end
    remove_column :users, :map_id
  end

  def down
    add_reference :users, :map, foreign_key: true, null: true
    User.all.find_each do |user|
      if user.maps.any?
        user.map_id = user.maps.first.id
        user.save
      end
    end
    drop_table :maps_users
  end
end
