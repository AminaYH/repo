# frozen_string_literal: true

class ThreatsEvaluatorLayerJob < ApplicationJob
  queue_as :default
  # queue_as :db_intensive

  def perform layer, feature_ids: nil, force: false
    ThreatsEvaluatorService.evaluate_layer_all_scenarii layer, feature_ids:, force:
  end
end
