class AddShowResourcesOnMapToMaps < ActiveRecord::Migration[7.2]
  def change
    add_column :maps, :show_resources_on_map, :boolean
  end
end
