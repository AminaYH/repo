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
  class ExternalApi < LayerFeatureEvaluator
    include Rails.application.routes.url_helpers

    SENT_VALUE_ATTRIBUTES = %I[id value occurs_at attribute_name time_interval updated_at].freeze
    SENT_BULLETIN_ATTRIBUTES = %I[id name issued_at updated_at].freeze
    attr_accessor :forecast_bulletin

    def self.profile_json_schema
      File.read Rails.root.join(__dir__, "external_api_config.json_schema").to_s
    end

    def self.parse_errors err
      Rails.logger.error err
      err.to_json
    end

    def external_data_source?
      true
    end

    validates :config,
              presence: true,
              json: {
                message: -> err { ExternalApi.parse_errors(err) },
                schema: profile_json_schema
              },
              if: -> { self.class.profile_json_schema.present? }

    def result_path forecast_bulletin = nil, args = {}
      if forecast_bulletin.is_a? Hash
        args = forecast_bulletin
        forecast_bulletin = nil
      end
      results_forecast_bulletin_layer_feature_evaluator_url(
        forecast_bulletin&.id || ":forecast_bulletin",
        id,
        protocol: Rails.env.production? ? "https" : "http",
        format: args[:format]
      )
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
      feature_results_forecast_bulletin_url ":forecast_bulletin"
    end

    def forecast_values_data_payload
      forecast_bulletin.features
                       .joins(forecast_values: :forecast_bulletin)
                       .select(:id, :name)
                       .where(forecast_values: {forecast_bulletins: {id: forecast_bulletin.id}})
                       .uniq
                       .map do |feature|
        data = feature.attributes
        data[:forecasts] = feature.forecast_values
                                  .joins(:forecast_bulletin)
                                  .where(forecast_bulletins: {id: forecast_bulletin.id})
                                  .map do |value|
          value.attributes.delete_if { |attr| !SENT_VALUE_ATTRIBUTES.include?(attr.to_sym) }
        end
        data
      end
    end

    def evaluate_features! forecast_bulletin
      return if config.blank?

      self.forecast_bulletin = forecast_bulletin
      request = {
        method: config["api"]["method"],
        url: config["api"]["endpoint"],
        headers: {"Content-Type" => "application/json"}
      }
      request[:payload] = data_payload
      request[:payload].merge! config["api"]["authentication"] if config["api"]["authentication"].present?
      request[:payload] = request[:payload].to_json
      Rails.logger.debug "Request: #{request.inspect}"
      RestClient::Request.execute request
    end

    # def analyze_registered_data!(_forecast_bulletin, _result_data)
    #   raise NotImplementedError, 'Implement this method in your subclass'
    # end
  end
end
