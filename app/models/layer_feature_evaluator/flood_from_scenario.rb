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
  class FloodFromScenario < LayerFeatureEvaluator
    attr_accessor :forecast_bulletin, :result_registering

    # delegate :organisation, to: :forecast_bulletin
    class_attribute :enabled, default: Settings.v1

    # @description: Evaluates the features of a layer, given a forecast bulletin
    # @param forecast_bulletin [ForecastBulletin] Forecast bulletin to evaluate
    # @raise [ArgumentError] If forecast bulletin is not a ForecastBulletin
    def evaluate_features! result_registering
      unless result_registering.is_a? ResultRegistering
        fail ArgumentError, "Expected ResultRegistering, got #{result_registering.class}"
      end

      bulletin = result_registering.forecast_bulletin

      fail ArgumentError, "Expected ForecastBulletin, got #{bulletin.class}" unless bulletin.is_a? ForecastBulletin

      feature_results = []
      treated_features = {}
      layers = {}
      bulletin.forecast_values.each do |forecast_value|
        interval = ((forecast_value.occurs_at - bulletin.issued_at) / 3600).to_i
        scenario = find_scenario bulletin.organisation, forecast_value
        next if scenario.nil?

        layers[interval] = (layers[interval] || []).push scenario.id
        scenario.implied_threats.with_configurations.each do |threat|
          if !treated_features[threat.feature_type].nil? && treated_features[threat.feature_type].include?(threat.feature_id)
            next
          end

          if threat[:hazard_limitation]
            if threat.impact.is_a? Array
              next unless threat.impact.any? { |h_area| h_area["h"] >= threat[:hazard_limitation] }
            elsif threat.impact.is_a? Hash
              next if !threat.impact["min_height"].nil? && threat.impact["min_height"] < threat[:hazard_limitation]
            end
          end

          feature_results.push(
            {
              feature_type: threat.feature_type,
              feature_id: threat.feature_id,
              is_functional: false,
              value_at: forecast_value[:occurs_at],
              estimated_by_type: bulletin.class.name,
              estimated_by_id: bulletin.id,
              evaluated_by_type: self.class.name,
              evaluated_by_id: id,
              result_registering_id: result_registering.id,
              evaluated_attribute: "h_max",
              details: threat.impact
            }
          )
          treated_features[threat.feature_type] = treated_features[threat.feature_type] || []
          treated_features[threat.feature_type].push threat.feature_id
        end
      end
      FeatureResult.insert_all feature_results # rubocop:disable Rails/SkipsModelValidations
      bulletin.update_column :layers, layers # rubocop:disable Rails/SkipsModelValidations
      bulletin.update_column :forecast_layer, "forecast-#{bulletin.id}" # rubocop:disable Rails/SkipsModelValidations
      LayerManager.refresh_tegola_forecast bulletin.organisation.workspace
      forecast_issue_date_s = bulletin.issued_at.to_s
      bulletin.organisation.maps.each do |map|
        Rails.cache.fetch "forecast_bulletin_impacts_#{bulletin.id}_#{result_registering.id}_#{map.id}",
                          expires_in: 30.days do
          res = {}
          map.layers.where(layer_type: [LayerType.stake, LayerType.dynamic]).find_each do |layer|
            res[layer.id] = layer.features.with_temporary_results(bulletin)
                                 .joins("LEFT JOIN feature_result_overrides ON feature_result_overrides.id=feature_results.feature_result_override_id")
                                 .select(
                                   "feature_results.feature_id, CASE WHEN feature_results.is_functional THEN NULL ELSE value_at-'" + forecast_issue_date_s + "' END as dys_in, feature_result_overrides.is_functional AS override_functional"
                                 ).to_h do |m|
              [
                m.feature_id,
                if m.override_functional.nil?
                  m.dys_in.nil? ? nil : (m.dys_in / 3600).to_i
                else
                  [m.override_functional, (m.dys_in.nil? ? nil : (m.dys_in / 3600).to_i)]
                end
              ]
            end
          end
          res
        end
      end
    end

    def find_scenario organisation, forecast_value
      organisation.scenario.imported.where(reference: forecast_value.feature).where("reference_level>=#{forecast_value.value}").order(:reference_level).first
    end
  end
end
