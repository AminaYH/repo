# frozen_string_literal: true
# == Schema Information
#
# Table name: layer_feature_evaluators
#
#  id                    :integer          not null, primary key
#  type                  :string           not null
#  feature_variable_id   :integer
#  uuid                  :uuid             not null
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  config                :jsonb
#  forecastable_model_id :integer
#
# Indexes
#
#  index_layer_feature_evaluators_on_feature_variable_id    (feature_variable_id)
#  index_layer_feature_evaluators_on_forecastable_model_id  (forecastable_model_id)
#

class LayerFeatureEvaluator
  ###
  # @description: Evaluators that converts a raw forecast value into another format
  ###
  class ValueFormatter < LayerFeatureEvaluator
    attr_accessor :forecast_bulletin

    def self.enabled?
      false # Disabled by default, to be enabled by subclasses
    end

    def evaluate_features! forecast_bulletin
      fail NotImplementedError
    end
  end
end
