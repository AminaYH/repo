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
  class Legacy < LayerFeatureEvaluator
    attr_accessor :forecast_bulletin, :result_registering

    class_attribute :enabled, default: Settings.v1
    @has_feature_variable = true
    BATCH_SIZE = 100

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

      add_missing_indexes! result_registering.forecast_bulletin
      self.class.connection.execute "SET statement_timeout TO '10min';"
      call_procedure! result_registering
      result_registering.forecast_bulletin.invalidate_layer_cache!
    end

    def call_procedure! result_registering
      custom_lfe_details_procedure = get_custom_procedure_name || "kp_mock_details"
      self.class.connection.execute "CALL kp_evaluate_forecast_bulletin(
        #{result_registering.forecast_bulletin.id},
        #{result_registering.id},#{id},
        '#{custom_lfe_details_procedure}'::text);" # coalesce this with the layer's request attribute
    end

    # @description: Gets an LFE procedure from plugins
    # @raise [PluginError] If several plugins at the same time expose a procedure
    # @return [String] Procedure name
    def get_custom_procedure_name
      procedure_names = Projections::Plugin.registered_plugins.values.map do |plugin|
        plugin.layer_feature_evaluator_details_procedure || nil
      end

      if procedure_names.size > 1
        fail PluginError, "Several plugins expose a layer feature evaluator details procedure: #{procedure_names}"
      end

      procedure_names.first
    end

    def add_missing_indexes! forecast_bulletin
      forecast_bulletin.requirements.includes(
        feature_dependency_config: %i[
          dependency
          layer
        ]
      ).find_each do |requirement|
        requirement.feature_dependency_config.create_indexes!
      end
    end
  end
end
