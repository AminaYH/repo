# frozen_string_literal: true

# Job to register results from outside of the application
class LayerStylePublisherJob < ApplicationJob
  retry_on ActiveStorage::FileNotFoundError, wait: :polynomially_longer, attempts: 3

  def perform layer_style
    Rails.logger.debug "Publishing LayerStyle##{layer_style.id} to Geoserver"
    layer_style.publish_to_geoserver!

    # LayerStyle is not obsolete anymore
    layer_style.touch # rubocop:disable Rails/SkipsModelValidations
  end
end
