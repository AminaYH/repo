# frozen_string_literal: true

# Import shapefile into PostGis and Geoserver
class LayerImporter < ApplicationJob
  extend Resque::Plugins::Retry
  @retry_limit = 3
  @retry_delay = 60

  def perform layer
    layer.import_shapefile!
    layer.update_column :is_imported, true # rubocop:disable Rails/SkipsModelValidations

    unless layer.geometry_type == "line" || layer.layer_type == LayerType.scenario
      layer.feature_class.cleanup_geometry!
    end

    layer.feature_class.add_center_and_bounds if [LayerType.scenario, LayerType.background].exclude? layer.layer_type

    if layer.layer_type.stake? || layer.layer_type.static? || layer.layer_type.dynamic?
      layer.feature_class.init_configurations
    end
    layer.feature_class.create_column_if_not_exists "geometry_updated_at", "timestamptz"
    layer.update_column :import_progress, 100 # rubocop:disable Rails/SkipsModelValidations

    TegolaRefresher.perform_later layer
    ThreatsEvaluatorLayerJob.perform_later layer if layer.layer_type.stake?
  end
end
