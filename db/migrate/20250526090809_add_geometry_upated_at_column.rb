class AddGeometryUpatedAtColumn < ActiveRecord::Migration[7.2]
  def up
    Layer.imported.each { |layer| layer.features.create_column_if_not_exists "geometry_updated_at", "timestamptz" }
  end
end
