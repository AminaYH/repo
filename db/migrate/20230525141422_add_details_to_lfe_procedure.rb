# frozen_string_literal: true

class AddDetailsToLfeProcedure < ActiveRecord::Migration[7.0]
  def up
    execute "DROP PROCEDURE IF EXISTS kp_evaluate_forecast_bulletin(bigint,bigint, bigint);"
    execute "DROP FUNCTION IF EXISTS kp_get_bulletin_evaluations_config(bigint);"
    execute "DROP PROCEDURE IF EXISTS kp_evaluate_features_for_bulletin(varchar, varchar, varchar, varchar, varchar, varchar, varchar, varchar, varchar, bigint, bigint, bigint);"
    execute "DROP FUNCTION IF EXISTS kp_mock_details(bigint, bigint, float, varchar);"
    execute <<-SQL

    CREATE OR REPLACE FUNCTION kp_mock_details(
      feature_id bigint,
      estimated_by_id bigint,
      forecast_value float,
      evaluated_feature_table varchar
    )
    RETURNS TABLE (details jsonb)
    AS $$
    DECLARE details jsonb;
    BEGIN

      RETURN query SELECT '{}'::jsonb as details;
    END;
    $$ LANGUAGE plpgsql;



    CREATE OR REPLACE PROCEDURE kp_evaluate_forecast_bulletin(
      forecast_bulletin_id bigint,
      feature_result_registering_id bigint,
      layer_feature_evaluator_id bigint,
      details_sql_function_name varchar
    )
    LANGUAGE plpgsql
    AS $$
    DECLARE
        evaluation record;
    BEGIN
        FOR evaluation IN SELECT * FROM kp_get_bulletin_evaluations_config($1)
        LOOP

        RAISE NOTICE '[PROC:kp_evaluate_forecast_bulletin] bulletin#% - %#% => %#%, req: % % %',
          evaluation.forecast_bulletin_id,
          evaluation.evaluated_feature_class,
          evaluation.evaluated_matching_attribute_name,
          evaluation.dependency_feature_class,
          evaluation.dependency_matching_attribute_name,
          evaluation.evaluated_compared_attribute_name,
          evaluation.comparator,
          evaluation.dependency_compared_attribute_name;
        RAISE NOTICE '[PROC:kp_evaluate_forecast_bulletin] CALL kp_evaluate_features_for_bulletin(''%'', ''%'', ''%'', ''%'', ''%'', ''%'', ''%'', ''%'', ''%'', %, %, %)',
          evaluation.evaluated_feature_table,
          evaluation.evaluated_feature_class,
          evaluation.dependency_feature_table,
          evaluation.dependency_feature_class,
          evaluation.evaluated_matching_attribute_name,
          evaluation.dependency_matching_attribute_name,
          evaluation.comparator,
          evaluation.evaluated_compared_attribute_name,
          evaluation.dependency_compared_attribute_name,
          forecast_bulletin_id,
          feature_result_registering_id,
          layer_feature_evaluator_id;
          CALL kp_evaluate_features_for_bulletin(
              evaluation.evaluated_feature_table,
              evaluation.evaluated_feature_class,
              evaluation.dependency_feature_table,
              evaluation.dependency_feature_class,
              evaluation.evaluated_matching_attribute_name,
              evaluation.dependency_matching_attribute_name,
              evaluation.comparator,
              evaluation.evaluated_compared_attribute_name,
              evaluation.dependency_compared_attribute_name,
              forecast_bulletin_id,
              feature_result_registering_id,
              layer_feature_evaluator_id,
              details_sql_function_name
            );
        END LOOP;
    END;
    $$;
    SQL

    execute <<-SQL
    CREATE OR REPLACE FUNCTION kp_get_bulletin_evaluations_config(
      id bigint
    )
      RETURNS TABLE (
        forecast_bulletin_id bigint,
        evaluated_layer_name character varying,
        evaluated_feature_table character varying,
        evaluated_feature_class character varying,
        evaluated_matching_attribute_name character varying,
        dependency_layer_name character varying,
        dependency_feature_table character varying,
        dependency_feature_class character varying,
        dependency_layer_id bigint,
        dependency_matching_attribute_name character varying,
        comparator character varying,
        evaluated_compared_attribute_name character varying,
        dependency_compared_attribute_name character varying
      ) AS
    $BODY$
    BEGIN
      RETURN QUERY
        SELECT
        forecast_bulletins.id AS forecast_bulletin_id,
        evaluated_layer.name AS evaluated_layer_name,
        evaluated_layer.sql_table AS evaluated_feature_table,
        evaluated_layer.feature_class_name AS evaluated_feature_class,
        feature_matching.feature_attribute AS evaluated_matching_attribute_name,
        dependency_layer.name AS dependency_layer_name,
        dependency_layer.sql_table AS dependency_feature_table,
        dependency_layer.feature_class_name AS dependency_feature_class,
        dependency_layer.id AS dependency_layer_id,
        feature_matching.dependency_attribute AS dependency_matching_attribute_name,

        requirements.comparator AS comparator,
        requirements.feature_attribute AS evaluated_compared_attribute_name,

        dependency_variable.name AS dependency_compared_attribute_name


      FROM forecast_bulletins
      INNER JOIN forecast_alternatives ON forecast_alternatives.id = forecast_bulletins.forecast_alternative_id
      INNER JOIN forecastable_models ON forecastable_models.id = forecast_alternatives.forecastable_model_id
      INNER JOIN requirements ON requirements.dependency_id = forecastable_models.id AND requirements.dependency_type = 'ForecastableModel'
      INNER JOIN layer_feature_evaluators AS evaluator ON evaluator.forecastable_model_id = forecastable_models.id
        AND evaluator.type = 'LayerFeatureEvaluator::Legacy'


      INNER JOIN feature_variables AS dependency_variable ON dependency_variable.id = requirements.dependency_variable_id
      INNER JOIN feature_dependency_configs AS feature_matching ON feature_matching.id = requirements.feature_dependency_config_id

      INNER JOIN layers AS dependency_layer ON dependency_layer.id = feature_matching.dependency_id
      INNER JOIN layers AS evaluated_layer ON evaluated_layer.id = feature_matching.layer_id
      WHERE forecast_bulletins.id = $1;

    END;
    $BODY$
      LANGUAGE plpgsql VOLATILE;

    SQL

    execute <<-SQL
    CREATE OR REPLACE PROCEDURE kp_evaluate_features_for_bulletin(
      evaluated_feature_table varchar,
      evaluated_feature_class varchar,
      dependency_feature_table varchar,
      dependency_feature_class varchar,
      evaluated_matching_attribute_name varchar,
      dependency_matching_attribute_name varchar,
      comparator varchar,
      evaluated_compared_attribute_name varchar,
      dependency_compared_attribute_name varchar,
      forecast_bulletin_id bigint,
      feature_result_registering_id bigint,
      layer_feature_evaluator_id bigint,
      details_sql_function_name varchar DEFAULT ''
    )
    LANGUAGE plpgsql
    AS $$
    DECLARE
      l_sql text;
      del_sql text;
      deleted_rows integer;
      feature_rows integer;
      all_rows integer;
      feature_entry record;
    BEGIN
  #{"    "}
  #{"    "}


      l_sql := format('
        WITH feature_results_to_insert AS (
          SELECT t1.*,
          row_number() over (partition by feature_id order by is_functional ASC, value_at ASC) as row_number
          FROM (
            SELECT
              ''%s'' AS feature_type,
              %I.ogc_fid AS feature_id,
              CASE
                WHEN %L = ''eq'' AND %I.%I = forecast_values.value THEN true
                WHEN %L = ''neq'' AND %I.%I != forecast_values.value THEN true
                WHEN %L = ''gt'' AND %I.%I > forecast_values.value THEN true
                WHEN %L = ''lt'' AND %I.%I < forecast_values.value THEN true
                WHEN %L = ''gte'' AND %I.%I >= forecast_values.value THEN true
                WHEN %L = ''lte'' AND %I.%I <= forecast_values.value THEN true
                ELSE false
              END AS is_functional,
              occurs_at AS value_at,
              ''ForecastBulletin'' AS estimated_by_type,
              forecast_bulletin_id AS estimated_by_id,
              NOW() AS created_at,
              NOW() AS updated_at,
              ''LayerFeatureEvaluator'' AS evaluated_by_type,
              %s AS evaluated_by_id,
              (SELECT a.details::jsonb FROM %s(%I.ogc_fid, forecast_bulletin_id, forecast_values.value, ''%s'') a) AS details,
              ''%s'' AS evaluated_attribute,
              %s AS result_registering_id
            FROM layers.%I
            INNER JOIN layers.%I ON %I.%I = %I.%I
            INNER JOIN forecast_values
              ON forecast_values.feature_id = %I.ogc_fid
              AND forecast_values.forecast_bulletin_id = %s
          ) t1
        )
        INSERT INTO feature_results (
          feature_type,
           feature_id,
        is_functional,
             value_at,
    estimated_by_type,
      estimated_by_id,
           created_at,
           updated_at,
    evaluated_by_type,
      evaluated_by_id,
              details,
  evaluated_attribute,
  result_registering_id
  ) SELECT#{" "}
          feature_type,
           feature_id,
        is_functional,
             value_at,
    estimated_by_type,
      estimated_by_id,
           created_at,
           updated_at,
    evaluated_by_type,
      evaluated_by_id,
              details,
  evaluated_attribute,
  result_registering_id FROM feature_results_to_insert WHERE row_number = 1;
        ',
      -- SELECT
      evaluated_feature_class,
      evaluated_feature_table,

      -- WHEN '='
      comparator,
      evaluated_feature_table,
      evaluated_compared_attribute_name,
      -- WHEN '!='
      comparator,
      evaluated_feature_table,
      evaluated_compared_attribute_name,
      -- WHEN '>'
      comparator,
      evaluated_feature_table,
      evaluated_compared_attribute_name,
      -- WHEN '<'
      comparator,
      evaluated_feature_table,
      evaluated_compared_attribute_name,
      -- WHEN '>='
      comparator,
      evaluated_feature_table,
      evaluated_compared_attribute_name,
      -- WHEN '<='
      comparator,
      evaluated_feature_table,
      evaluated_compared_attribute_name,
      --
      layer_feature_evaluator_id,
      -- WHEN 'details'
      details_sql_function_name,
      evaluated_feature_table,
      evaluated_feature_table,
      --
      evaluated_compared_attribute_name,
      feature_result_registering_id,
      -- FROM
      evaluated_feature_table,
      -- INNER JOIN dependency_feature_table
      dependency_feature_table,
      -- ON
      evaluated_feature_table,
      evaluated_matching_attribute_name,
      dependency_feature_table,
      dependency_matching_attribute_name,
      -- INNER JOIN feature_results
      -- ON
      dependency_feature_table,
      forecast_bulletin_id,
      -- WHERE
      evaluated_feature_table,
      evaluated_feature_table,

      dependency_feature_table,
      evaluated_feature_table,
      evaluated_matching_attribute_name,
      dependency_feature_table,
      dependency_matching_attribute_name,

      dependency_feature_table,
      forecast_bulletin_id,
      evaluated_feature_table
      );


      WITH deleted AS (
        DELETE FROM feature_results
        WHERE feature_type = evaluated_feature_class
        AND estimated_by_type = 'ForecastBulletin'
        AND estimated_by_id = forecast_bulletin_id RETURNING *
      ) SELECT count(*) INTO deleted_rows FROM deleted;
      SELECT COUNT(*) INTO feature_rows FROM feature_results WHERE feature_type = evaluated_feature_class AND estimated_by_type = 'ForecastBulletin' AND estimated_by_id = forecast_bulletin_id;
      SELECT COUNT(*) INTO all_rows FROM feature_results WHERE feature_type = evaluated_feature_class AND estimated_by_type = 'ForecastBulletin' AND estimated_by_id = forecast_bulletin_id;
      RAISE NOTICE 'Deleted % out of % (total: %) feature results from bulletin #%', deleted_rows, feature_rows, all_rows, forecast_bulletin_id;

      RAISE NOTICE 'Query: %', l_sql;
      EXECUTE l_sql;
    END;
    $$;
    SQL
  end

  def down
    execute "DROP PROCEDURE IF EXISTS kp_evaluate_forecast_bulletin(bigint,bigint, bigint, varchar);"
    execute "DROP FUNCTION IF EXISTS kp_get_bulletin_evaluations_config(bigint);"
    execute "DROP PROCEDURE IF EXISTS kp_evaluate_features_for_bulletin(varchar, varchar, varchar, varchar, varchar, varchar, varchar, varchar, varchar, bigint, bigint, bigint, varchar);"
    execute "DROP FUNCTION IF EXISTS kp_mock_details(bigint, bigint, float, varchar);"
  end
end
