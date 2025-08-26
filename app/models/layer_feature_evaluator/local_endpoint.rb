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
  # @description: Projections' default layer features evaluator
  ###
  class LocalEndpoint < LayerFeatureEvaluator
    include Rails.application.routes.url_helpers

    SENT_VALUE_ATTRIBUTES = %I[id value occurs_at attribute_name time_interval updated_at].freeze
    SENT_BULLETIN_ATTRIBUTES = %I[id name issued_at updated_at].freeze
    attr_accessor :forecast_bulletin

    PROFILE_JSON_SCHEMA = File.read Rails.root.join(__dir__, "local_endpoint_config.json_schema").to_s
    validates :config,
              presence: true,
              json: {
                message: -> err { ExternalApi.parse_errors(err) },
                schema: PROFILE_JSON_SCHEMA
              }

    def self.parse_errors err
      err.to_json
    end

    def data_payload
      {
        evaluator_id: uuid,
        result_endpoint: result_endpoint_data_payload,
        bulletin: forecast_bulletin_data_payload,
        forecasts: forecast_values_data_payload
      }
    end

    def forecast_bulletin_data_payload
      attributes = forecast_bulletin.attributes
      attributes.delete_if { |attr| !SENT_BULLETIN_ATTRIBUTES.include?(attr.to_sym) }
      attributes
    end

    def result_endpoint_data_payload
      feature_results_forecast_bulletin_url forecast_bulletin
    end

    def forecast_values_data_payload
      forecast_bulletin.features.joins(forecast_values: :forecast_bulletin)
                       .where(forecast_values: {forecast_bulletins: {id: forecast_bulletin.id}})
                       .map do |feature|
        feature.forecast_values
               .joins(:forecast_bulletin)
               .where(forecast_bulletins: {id: forecast_bulletin.id})
               .map do |value|
          data = value.attributes
          data.delete_if { |attr| !SENT_VALUE_ATTRIBUTES.include?(attr.to_sym) }
          # data.merge!(station: feature.lbstationh)
          data
        end
      end
    end

    def evaluate_features! forecast_bulletin
      # NoOp
    end
  end
end
