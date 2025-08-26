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
  class FloodZich < LayerFeatureEvaluator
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

      forecast_bulletin = result_registering.forecast_bulletin
      organisation = forecast_bulletin.forecastable_model.organisation
      zichs_layer = Layer.where(name: "ZICH", organisation:).first
      fail ArgumentError, "Cannot find \"ZICH\" layer. This layer is mandatory for this evaluator" if zichs_layer.nil?

      stations_layer = Layer.where(name: "Stations de hauteur d'eau", organisation:).first

      add_missing_indexes! result_registering.forecast_bulletin
      execute_sql! "SET statement_timeout TO '30min';"

      result_table = "#{forecast_bulletin.id}_#{result_registering.started_at.iso8601(0).delete("-").delete(":")}"
      layer_result_table = "\"#{zichs_layer.schema}\".\"#{result_table}\""

      begin
        execute_sql! "DROP TABLE #{layer_result_table}"
        execute_sql! "DROP INDEX idx_#{result_table}_geom"
        execute_sql! "DROP INDEX idx_#{result_table}_interval"
      rescue ActiveRecord::StatementInvalid
        Rails.logger.info "Table doesnt exists"
      end

      execute_sql! %{
        SELECT z.*, time_interval AS interval
        INTO #{layer_result_table}
        FROM projections.forecast_values AS v
        JOIN #{stations_layer.sql_table_with_schema} AS f
        ON v.feature_id = f.ogc_fid
        JOIN  #{zichs_layer.sql_table_with_schema}  AS z
        ON z.gauging_station_name = f.station_re
        AND z.hauteur_eau_station = COALESCE((
            SELECT MAX(z2.hauteur_eau_station)
            FROM  #{zichs_layer.sql_table_with_schema}  AS z2
            WHERE z2.gauging_station_name = f.station_re
            AND z2.hauteur_eau_station <= v.value
        ),(
            SELECT MAX(z2.hauteur_eau_station)
            FROM  #{zichs_layer.sql_table_with_schema}  AS z2
            WHERE z2.gauging_station_name = f.station_re
        ))
        WHERE forecast_bulletin_id=#{forecast_bulletin.id};
      }

      execute_sql! "CREATE INDEX idx_#{result_table}_geom ON #{layer_result_table}  USING GIST(wkb_geometry)"
      execute_sql! "CREATE INDEX idx_#{result_table}_interval ON #{layer_result_table} (interval)"

      forecast_bulletin.feature_results.delete_all
      Layer.where(schema: organisation.workspace, layer_type: LayerType.dynamic).find_each do |layer|
        sql = "INSERT INTO feature_results (feature_type,feature_id,is_functional,value_at,estimated_by_type,estimated_by_id,created_at,updated_at,evaluated_by_type,evaluated_by_id,details,evaluated_attribute,result_registering_id) SELECT '#{layer.feature_class_name}' AS feature_type, a.ogc_fid AS feature_id, false AS is_functional, '#{forecast_bulletin.issued_at.iso8601 0}'::timestamp + (MIN(b.interval)||' hour')::interval AS value_at, 'ForecastBulletin' AS estimated_by_type, #{forecast_bulletin.id} AS estimated_by_id, NOW() AS created_at, NOW() as updated_at, 'LayerFeatureEvaluator' AS evaluated_by_type, #{id} AS evaluated_by_id, '{}'::jsonb AS details, 'hauteur_max' AS evaluated_attribute, #{result_registering.id} AS result_registering_id FROM #{layer.sql_table_with_schema} a JOIN #{layer_result_table} b ON ST_Intersects(a.wkb_geometry, b.wkb_geometry) #{layer.sql_table == "troncons_de_route_features" ? " AND a.pos_sol='0'" : ""} GROUP BY (a.ogc_fid)"
        execute_sql! sql
      end

      # result_registering.forecast_bulletin.invalidate_layer_cache!
      layer_result_table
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

    def execute_sql! sql
      ActiveRecord::Base.connection_pool.with_connection { |con| con.exec_query sql }
    end
  end
end
