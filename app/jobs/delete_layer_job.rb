# frozen_string_literal: true

# Job to delete layers from geoserver
class DeleteLayerJob < ApplicationJob
  def perform layer
    service = GeoserverService.new layer
    service.delete_layer!
    service.delete_feature_type!
    service.delete_layer_style!

    layer.drop_features!
  end
end
