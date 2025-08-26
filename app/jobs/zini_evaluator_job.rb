class ZiniEvaluatorJob < ApplicationJob
  queue_as :default
  # queue_as :db_intensive

  ROAD_NAME = "Tronçons de route"
  MAJOR_ROAD_NAME = "Axes routiers"
  BUILDING_NAME = "Bâtiments"
  DISTRICT_NAME = "Quartier d'habitation"

  def perform organisation, scenario
    evaluate_buildings organisation, scenario
    evaluate_features organisation, scenario
    evaluate_districts organisation, scenario
  end

  private

  def evaluate_buildings organisation, scenario
    stakes = organisation.layers.where name: BUILDING_NAME

    stakes.each do |layer|
      p "Evaluating #{layer.feature_class_name} x #{scenario.name}"
      zini = organisation.layers.scenario.find_by layers: scenario.layers.sub("zich", "zini")
      execute_sql! "SET statement_timeout TO '60min';"

      next unless zini

      sql = %{
        INSERT INTO feature_threats(impact, created_at,updated_at, feature_type,feature_id,scenario_id)
        SELECT ('{"network_impacts":"' || submersion || '"}')::jsonb as details,
                NOW(), NOW(),
                '#{layer.feature_class_name}' as feature_type,
                ogc_fid AS feature_id,
                #{zini.id} AS scenario_id
        FROM (
            SELECT b.ogc_fid, submersion
            FROM #{layer.sql_table_with_schema} b
            JOIN #{scenario.sql_table_with_schema} z ON St_Intersects(b.wkb_geometry,z.wkb_geometry)
            GROUP BY b.ogc_fid, submersion
        ) a GROUP BY ogc_fid, submersion HAVING COUNT(*) >0
      }
      begin
        execute_sql! sql
      rescue StandardError => error
        Rails.logger.error error.message
        next
      end
    end
  end

  def evaluate_features organisation, scenario
    stakes = organisation.layers.stake
                         .where.not(geometry_type: "line")
                         .where.not(name: DISTRICT_NAME)
                         .map { |l| l.child? ? l.parent : l }
                         .uniq
    buildings = organisation.layers.find_by name: BUILDING_NAME
    roads = organisation.layers.find_by name: ROAD_NAME
    stakes.each do |layer|
      p "Evaluating #{layer.feature_class_name} x #{scenario.name}"
      zini = organisation.layers.scenario.find_by layers: scenario.layers.sub("zich", "zini")
      execute_sql! "SET statement_timeout TO '60min';"
      next unless zini

      FeatureThreat.where(feature_type: layer.feature_class_name, scenario_id: scenario.id).destroy_all

      sql_insert = %{
        INSERT INTO feature_threats(impact, created_at,updated_at, feature_type,feature_id,scenario_id)
        SELECT jsonb_build_object('areas', JSON_AGG(ROW(a.h, a.impacted_area)::area_impact), 'zini', MAX(COALESCE(zini,0))) as details,
                NOW(), NOW(),
                '#{layer.feature_class_name}' as feature_type,
                ogc_fid AS feature_id,
                #{scenario.id} AS scenario_id
        FROM (
            SELECT b.ogc_fid, h_min as h,  MAX(COALESCE(zini,0)) as zini, SUM(ST_Area(St_Intersection(b.wkb_geometry,z.wkb_geometry)) / CASE WHEN St_area(b.wkb_geometry) = 0 THEN 1 ELSE St_area(b.wkb_geometry) END) AS impacted_area
            FROM #{layer.sql_table_with_schema} b
            JOIN }
      sql_insert += if zini
                      %{
            (
              SELECT wkb_geometry, h_min, NULL as zini FROM #{scenario.sql_table_with_schema} WHERE simplify=0
              UNION ALL
              SELECT wkb_geometry, NULL AS h_min, niv as zini FROM #{zini.sql_table_with_schema}
            ) z  ON St_intersects(b.wkb_geometry,z.wkb_geometry)
      }
                    else
                      %{
          #{scenario.sql_table_with_schema} z ON  St_intersects(b.wkb_geometry,z.wkb_geometry) AND z.simplify=0
        }
                    end
      sql_insert += %{
            GROUP BY b.ogc_fid, h_min
        ) a GROUP BY ogc_fid HAVING COUNT(*) >0
      }
      sql_update_buildings = %(
        UPDATE projections.feature_threats t
        SET impact=jsonb_set(impact,'{buildings}', building_impact::jsonb)
        FROM (
            SELECT id, json_object_agg(building_type, json_build_object('total',total_buildings, 'impacted', impacted_buildings, 'zini_impacted', zini_impacted_buildings)) AS building_impact
            FROM (
                SELECT  t.id,
                        building_type,
                        COUNT(*) AS total_buildings,
                        SUM(CASE WHEN tb.id IS NOT NULL THEN 1 ELSE 0 END
                            ) AS impacted_buildings,
                        SUM(CASE WHEN tb.id IS NULL AND tzi.id IS NOT NULL THEN 1 ELSE 0 END
                            ) AS zini_impacted_buildings
                FROM projections.feature_threats t
                JOIN #{layer.sql_table_with_schema} z ON t.feature_type='#{layer.feature_class_name}' AND t.feature_id = z.ogc_fid
                JOIN #{buildings.sql_table_with_schema} b ON ST_Contains(ST_Buffer(z.wkb_geometry,10), b.wkb_geometry)
                LEFT JOIN projections.feature_threats tb ON tb.feature_type='#{buildings.feature_class_name}' AND tb.feature_id=b.ogc_fid AND t.scenario_id=tb.scenario_id
                LEFT JOIN projections.feature_threats tzi ON tzi.feature_type='#{buildings.feature_class_name}' AND tzi.feature_id=b.ogc_fid AND tzi.scenario_id=#{zini.id}
                WHERE t.scenario_id = #{scenario.id}
                GROUP BY 1,2
            ) building_types
            GROUP BY 1
        ) buildings_summary
        WHERE buildings_summary.id=t.id
      )
      sql_update_roads = %(
        UPDATE projections.feature_threats t
        SET impact=jsonb_set(impact,'{roads}', road_impact::jsonb)
        FROM (
            SELECT  t.id,
                    json_build_object('total',COUNT(*), 'impacted', SUM(CASE WHEN tb.id IS NOT NULL THEN 1 ELSE 0 END)) AS road_impact
            FROM projections.feature_threats t
            JOIN #{layer.sql_table_with_schema} z ON t.feature_type='#{layer.feature_class_name}' AND t.feature_id = z.ogc_fid
            JOIN #{roads.sql_table_with_schema} b ON ST_Contains(ST_Buffer(z.wkb_geometry,10), b.wkb_geometry)
            LEFT JOIN projections.feature_threats tb ON tb.feature_type='#{roads.feature_class_name}' AND tb.feature_id=b.ogc_fid AND t.scenario_id=tb.scenario_id
            WHERE t.scenario_id = #{scenario.id}
            GROUP BY 1
        ) roads_summary
        WHERE roads_summary.id=t.id
      )
      begin
        execute_sql! sql_insert
        execute_sql! sql_update_buildings
        execute_sql! sql_update_roads
      rescue StandardError => error
        Rails.logger.error error.message
        next
      end
    end
  end

  def evaluate_districts organisation, scenario
    stakes = organisation.layers.stake.where name: DISTRICT_NAME
    buildings = organisation.layers.find_by name: BUILDING_NAME
    roads = organisation.layers.find_by name: ROAD_NAME
    stakes.each do |layer|
      zini = organisation.layers.scenario.find_by layers: scenario.layers.sub("zich", "zini")
      next unless zini

      FeatureThreat.where(feature_type: layer.feature_class_name, scenario_id: scenario.id).destroy_all

      p "Evaluating #{layer.feature_class_name} x #{scenario.name}"
      execute_sql! "SET statement_timeout TO '60min';"

      sql_insert = %{
        INSERT INTO feature_threats(impact, created_at,updated_at, feature_type,feature_id,scenario_id)
        SELECT jsonb_set('{}','{buildings}', building_impact::jsonb) as details,
                NOW(), NOW(),
                '#{layer.feature_class_name}' as feature_type,
                ogc_fid AS feature_id,
                #{scenario.id} AS scenario_id
        FROM (
            SELECT ogc_fid, json_object_agg(building_type, json_build_object('total',total_buildings, 'impacted', impacted_buildings, 'zini_impacted', zini_impacted_buildings)) AS building_impact
            FROM (
                SELECT  z.ogc_fid,
                        building_type,
                        (SELECT COUNT(*) FROM
                          #{buildings.sql_table_with_schema} b2
                          WHERE ST_Contains(z.wkb_geometry, b2.wkb_geometry)
                          AND b2.building_type=b.building_type
                        ) AS total_buildings,
                        SUM(CASE WHEN tb.id IS NOT NULL THEN 1 ELSE 0 END
                            ) AS impacted_buildings,
                        SUM(CASE WHEN tb.id IS NULL AND tzi.id IS NOT NULL THEN 1 ELSE 0 END
                            ) AS zini_impacted_buildings
                FROM #{layer.sql_table_with_schema} z
                JOIN #{buildings.sql_table_with_schema} b ON ST_Contains(z.wkb_geometry, b.wkb_geometry)
                LEFT JOIN projections.feature_threats tb ON tb.feature_type='#{buildings.feature_class_name}' AND tb.feature_id=b.ogc_fid AND tb.scenario_id=#{scenario.id}
                LEFT JOIN projections.feature_threats tzi ON tzi.feature_type='#{buildings.feature_class_name}' AND tzi.feature_id=b.ogc_fid AND tzi.scenario_id=#{zini.id}
                WHERE building_type IN ('skyscraper','group_housing','individual_housing') AND (tb.id IS NOT NULL OR tzi.id IS NOT NULL)
                GROUP BY z.ogc_fid, building_type, z.wkb_geometry
            ) building_types
            GROUP BY 1
        ) buildings_summary
      }

      sql_update_roads = %(
        UPDATE projections.feature_threats t
        SET impact=jsonb_set(impact,'{roads}', road_impact::jsonb)
        FROM (
            SELECT  t.id,
                    json_build_object('total',COUNT(*), 'impacted', SUM(CASE WHEN tb.id IS NOT NULL THEN 1 ELSE 0 END)) AS road_impact
            FROM projections.feature_threats t
            JOIN #{layer.sql_table_with_schema} z ON t.feature_type='#{layer.feature_class_name}' AND t.feature_id = z.ogc_fid AND t.scenario_id = #{scenario.id}
            JOIN #{roads.sql_table_with_schema} b ON ST_Contains(z.wkb_geometry, b.wkb_geometry)
            LEFT JOIN projections.feature_threats tb ON tb.feature_type='#{roads.feature_class_name}' AND tb.feature_id=b.ogc_fid AND tb.scenario_id = #{scenario.id}
            GROUP BY 1
        ) roads_summary
        WHERE roads_summary.id=t.id
      )
      begin
        execute_sql! sql_insert
        execute_sql! sql_update_roads
      rescue StandardError => error
        Rails.logger.error error.message
        next
      end
    end
  end
end
