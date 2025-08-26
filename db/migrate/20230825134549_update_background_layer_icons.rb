# frozen_string_literal: true

# Update background layer icons created by seeds
class UpdateBackgroundLayerIcons < ActiveRecord::Migration[7.0]
  def change
    {
      OSM: "globe",
      Sombre: "moon",
      Ortho: "satellite"
    }.each do |name, icon|
      layer = Layer.find_by(name:)
      next if layer.blank?

      layer.update! fa_icon: icon
    end
  end
end
