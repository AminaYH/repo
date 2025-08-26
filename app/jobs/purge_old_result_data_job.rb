# frozen_string_literal: true

class PurgeOldResultDataJob < ApplicationJob
  queue_as :purge

  def perform forecastable_model, delay = 1.month
    Rails.logger.info "PurgeOldResultDataJob: Purging old result data (older than #{delay.inspect}) for #{forecastable_model}"
    ResultRegistering.with_attached_result_data
                     .where("created_at < ?", delay.ago)
                     .where(layer_feature_evaluator: forecastable_model.layer_feature_evaluators)
                     .map(&:result_data)
                     .filter(&:attached?)
                     .map(&:attachment)
                     .each do |attachment|
      Rails.logger.info "PurgeOldResultDataJob: Deleting #{attachment.filename}"
      attachment.purge
    end
  end
end
