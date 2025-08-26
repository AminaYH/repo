# frozen_string_literal: true

class AddSlugToMaps < ActiveRecord::Migration[7.2]
  def up
    add_column :maps, :slug, :string
    Map.all.find_each do |map|
      map.set_slug
      map.save
    end
  end

  def down
    remove_column :maps, :slug
  end
end
