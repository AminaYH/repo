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
  # @note: This class is used to evaluate the features of a layer, given a forecast bulletin
  ###
  class FloodToScenario < LayerFeatureEvaluator
    attr_accessor :forecast_bulletin, :result_registering

    class_attribute :enabled, default: Settings.v1

    # @description: Evaluates the features of a layer, given a forecast bulletin
    # @param forecast_bulletin [ForecastBulletin] Forecast bulletin to evaluate
    # @raise [ArgumentError] If forecast bulletin is not a ForecastBulletin
    def evaluate_features! result_registering
      unless result_registering.is_a? ResultRegistering
        fail ArgumentError, "Expected ResultRegistering, got #{result_registering.class}"
      end

      unless result_registering.forecast_bulletin.is_a? ForecastBulletin
        fail ArgumentError, "Expected ForecastBulletin, got #{result_registering.forecast_bulletin.class}"
      end

      result_registering.forecast_bulletin.forecast_values.each do |forecast_value|
        scenario = find_scenario forecast_value
        forecast_value.human_readable_value = scenario
        forecast_value.save!
      end
    end

    def find_scenario forecast_value
      entity_name = forecast_value.feature.public_send forecast_value.attribute_name

      # TODO: This is a temporary solution, we need to find a better way to do this. Maybe a real
      #       uploadable CSV file? Based on Enedis, some scenarios are calculated based
      #       on many stations.
      csv_text = %(Nom des stations,R0.50,R0.55,R0.60,R0.70,R0.80,R0.85,R0.90,R1.0,R1.05,R1.15
      Alfortville,2.05,2.55,3.01,3.68,4.28,4.6,4.99,5.55,5.87,6.55
      Paris,4.81,5.26,5.66,6.31,6.88,7.19,7.58,8.12,8.43,9.1
      Chatou,4.43,4.79,5.15,5.76,6.31,6.58,6.88,7.3,7.54,8.02
      Corbeil-Essonnes,3.43,3.81,4.2,4.92,5.47,5.59,5.94,6.38,6.65,7.16
      Creteil,2.98,3.43,3.83,4.47,5.07,5.37,5.75,6.3,6.62,7.28
      Gournay,5.09,5.36,5.63,6.03,6.41,6.6,6.81,7.11,7.28,7.61
      Chalifert,3.61,3.85,4.09,4.44,4.8,4.97,5.17,5.46,5.62,5.92)

      scenario = nil
      CSV.parse csv_text, headers: true do |row|
        station_name = row[0].strip
        next if station_name.casecmp(entity_name).nonzero?

        scenarios = row.headers[1..]
        scenarios.each do |header|
          if row[header].to_f >= forecast_value.value
            scenario = header
            break
          end
        end
        scenario ||= scenarios.last
      end
      scenario
    end
  end
end
