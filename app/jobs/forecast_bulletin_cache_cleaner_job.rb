# frozen_string_literal: true

class ForecastBulletinCacheCleanerJob < ApplicationJob
  queue_as :default

  def perform forecast_bulletin, results_updated_at = nil
    Rails.logger.info "Deleting GeoWebCache for bulletin ##{forecast_bulletin.id} (#{results_updated_at} - #{results_updated_at.to_f})"
    Layer.dynamic.all.find_each do |layer|
      service = GeoserverService.new layer
      service.clear_forecast_cache! forecast_bulletin, results_updated_at
    end
  end
end
