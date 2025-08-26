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
  class SwimwaterContamination < LayerFeatureEvaluator
    attr_accessor :forecast_bulletin, :result_registering

    class_attribute :enabled, default: Settings.v1
    @has_feature_variable = false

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

      conf = config
      max_level = conf["max_level"]
      h_morning = conf["h_morning"]
      h_afternoon = conf["h_afternoon"]
      h_evening = conf["h_evening"]
      forecast_bulletin = result_registering.forecast_bulletin
      organisation = forecast_bulletin.forecastable_model.organisation
      contamination_layer = forecast_bulletin.layers
      if contamination_layer.nil?
        fail ArgumentError, "Cannot find \"Forecasted\" layer. This layer is mandatory for this evaluator"
      end

      layer = feature_variable.layer

      add_missing_indexes! result_registering.forecast_bulletin
      execute_sql! "SET statement_timeout TO '30min';"

      layer_result_table = "\"#{organisation.workspace}\".\"#{contamination_layer}\""

      forecast_bulletin.feature_results.delete_all
      sql = %{
        INSERT INTO feature_results
        (feature_type,feature_id,is_functional,value_at,
          estimated_by_type,estimated_by_id,created_at,updated_at,
          evaluated_by_type,evaluated_by_id,details,evaluated_attribute,
          result_registering_id)
          SELECT feature_type,feature_id,is_functional,value_at,
          estimated_by_type,estimated_by_id,created_at,updated_at,
          evaluated_by_type,evaluated_by_id,details,evaluated_attribute,
          result_registering_id FROM
          (
          SELECT '#{layer.feature_class_name}' AS feature_type,
                  a.ogc_fid AS feature_id, MAX(b.level)<=#{max_level} AS is_functional,
                  date_trunc('day', timestamp_at) + (CASE WHEN hour_at BETWEEN #{h_morning} AND #{h_afternoon} THEN #{h_morning} WHEN hour_at BETWEEN #{h_afternoon} AND #{h_evening} THEN #{h_afternoon} ELSE NULL END||' hour')::interval AS value_at,
                  'ForecastBulletin' AS estimated_by_type,
                  #{forecast_bulletin.id} AS estimated_by_id,
                  NOW() AS created_at,
                  NOW() as updated_at,
                  'LayerFeatureEvaluator' AS evaluated_by_type,
                  #{id} AS evaluated_by_id,
                  jsonb_build_object('max_level',MAX(b.level)) AS details,
                  'concentration_max' AS evaluated_attribute,
                  #{result_registering.id} AS result_registering_id
          FROM #{layer.sql_table_with_schema} a
          JOIN
          (SELECT EXTRACT(HOUR FROM timestamp_at) as hour_at, * FROM
            (SELECT '#{forecast_bulletin.issued_at.iso8601 0}'::timestamp + (timestep||' hour')::interval AS timestamp_at, * FROM  #{layer_result_table}) c
          ) b ON ST_Intersects(a.wkb_geometry, b.wkb_geometry)
          GROUP BY a.ogc_fid, value_at
        ) a WHERE value_at IS NOT NULL
      }
      execute_sql! sql

      add_missing_columns!
      update_columns! result_registering
      layer_result_table
    end

    def add_missing_columns!
      horizons = config["horizons"]
      horizons.each do |c|
        Rails.logger.info "Checking #{c}"
        execute_sql! %(
          ALTER TABLE #{feature_variable.layer.sql_table_with_schema}
          ADD COLUMN IF NOT EXISTS #{c} BOOLEAN;
      )
      end
    end

    def update_columns! result_registering
      conf = config
      table = feature_variable.layer.sql_table_with_schema
      conf["horizons"].each do |c|
        d = c[1].to_i
        h = conf["h_morning"]
        h = conf["h_afternoon"] if c.length == 3

        time = result_registering.forecast_bulletin.issued_at.beginning_of_day + d.day + h.hour
        Rails.logger.info "Evaluating #{time}"
        execute_sql! %(
          UPDATE #{table} SET #{c}=is_functional
          FROM feature_results
          WHERE result_registering_id=#{result_registering.id}
          AND feature_id=#{table}.ogc_fid AND value_at='#{time.iso8601 0}'
        )
      end
    end

    def execute_sql! sql
      ActiveRecord::Base.connection_pool.with_connection { |con| con.exec_query sql }
    end

    def config
      config = {} if config.nil?
      config["max_level"] ||= config.fetch "max_level", 5000
      config["horizons"] ||= config.fetch "evaluated_horizons", %w[d0 d05 d1 d2]
      config["h_morning"] ||= config.fetch "h_morning", 5
      config["h_afternoon"] ||= config.fetch "h_afternoon", 11
      config["h_evening"] ||= config.fetch "h_evening", 17
      config
    end

    def add_missing_indexes! forecast_bulletin
    end
  end
end
