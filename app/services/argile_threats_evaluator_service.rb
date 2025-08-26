# frozen_string_literal: true

# Service to import zich result
module ArgileThreatsEvaluatorService
  module_function

  ROAD_NAME = "Tronçons de route"
  MAJOR_ROAD_NAME = "Axes routiers"
  BUILDING_NAME = "Bâtiments"
  DISTRICT_NAME = "Quartier d'habitation"

  def destroy_existing scenario, layer, feature_ids: nil
    to_delete = scenario.implied_threats.where feature_type: (layer.child? ? layer.parent : layer).feature_class_name
    feature_ids = layer.features.pluck :id if layer.child? && !feature_ids

    to_delete = to_delete.where feature_id: feature_ids if feature_ids
    to_delete.delete_all
  end

  def threats_exists? layer, scenario, feature_ids: nil
    fts = FeatureThreat.where feature_type: layer.feature_class_name, scenario_id: scenario.id
    fts = fts.where(feature_id: feature_ids) if feature_ids
    fts.any?
  end

  def evaluate_buildings organisation, scenario, feature_ids: nil, force: false
    layer = organisation.layers.find_by name: BUILDING_NAME
    destroy_existing(scenario, layer, feature_ids:) if force
    return if threats_exists?(layer, scenario, feature_ids:)

    Rails.logger.info "Evaluating #{layer.feature_class_name} x #{scenario.name}"
    execute_sql! "SET statement_timeout TO '60min';"

    sql = %{
      INSERT INTO feature_threats(impact, created_at,updated_at, feature_type,feature_id,scenario_id)
      SELECT DISTINCT ON (ogc_fid)
            ('{"alea":"' || alea || '"}')::jsonb as details,
              NOW(), NOW(),
              '#{layer.feature_class_name}' as feature_type,
              ogc_fid AS feature_id,
              #{scenario.id} AS scenario_id
      FROM (
          SELECT b.ogc_fid, alea
          FROM #{layer.sql_table_with_schema} b
          JOIN #{scenario.sql_table_with_schema} z ON St_Intersects(b.wkb_geometry,z.wkb_geometry) AND z.simplify=0
          WHERE alea IN ('Moyen','Fort')
          GROUP BY b.ogc_fid, alea
      ) a
      #{feature_ids ? " WHERE a.ogc_fid IN " + feature_ids.to_s.tr("[", "(").tr("]", ")") : ""}
      GROUP BY ogc_fid, alea HAVING COUNT(*) >0
      ORDER BY ogc_fid, CASE alea WHEN 'Fort' THEN 1 WHEN 'Moyen' THEN 2 ELSE 3 END
    }
    begin
      execute_sql! sql
    rescue StandardError => error
      Rails.logger.error error.message
    end
  end

  def evaluate_roads organisation, scenario, feature_ids: nil, force: false
    layer = organisation.layers.find_by name: ROAD_NAME

    destroy_existing(scenario, layer, feature_ids:) if force
    return if threats_exists?(layer, scenario, feature_ids:)

    Rails.logger.info "Evaluating #{layer.feature_class_name} x #{scenario.name}"

    execute_sql! "SET statement_timeout TO '60min';"

    sql = %{
        INSERT INTO feature_threats(impact, created_at,updated_at, feature_type,feature_id,scenario_id)
        SELECT DISTINCT ON (ogc_fid)
                ('{"alea":"' || alea || '"}')::jsonb as details,
                NOW(), NOW(),
                '#{layer.feature_class_name}' as feature_type,
                ogc_fid AS feature_id,
                #{scenario.id} AS scenario_id
        FROM (
            SELECT b.ogc_fid, alea
            FROM #{layer.sql_table_with_schema} b
            JOIN #{scenario.sql_table_with_schema} z ON  St_intersects(b.wkb_geometry,z.wkb_geometry) AND z.simplify=0
            AND pos_sol<>'1'
            WHERE alea IN ('Moyen','Fort')
            GROUP BY b.ogc_fid, alea
        ) a
        #{feature_ids ? " WHERE a.ogc_fid IN " + feature_ids.to_s.tr("[", "(").tr("]", ")") : ""}
        GROUP BY ogc_fid, alea HAVING COUNT(*) >0
        ORDER BY ogc_fid, CASE alea WHEN 'Fort' THEN 1 WHEN 'Moyen' THEN 2 ELSE 3 END
      }
    begin
      execute_sql! sql
    rescue StandardError => error
      Rails.logger.error error.message
      nil
    end
  end

  def evaluate_major_roads organisation, scenario, feature_ids: nil, force: false
    road_parts = organisation.layers.find_by name: ROAD_NAME
    layer = organisation.layers.find_by name: MAJOR_ROAD_NAME

    destroy_existing(scenario, layer, feature_ids:) if force
    return if threats_exists?(layer, scenario, feature_ids:)

    Rails.logger.info "Evaluating #{layer.feature_class_name} x #{scenario.name}"

    execute_sql! "SET statement_timeout TO '60min';"

    sql = %{
        INSERT INTO feature_threats(impact, created_at,updated_at, feature_type,feature_id,scenario_id)
        SELECT jsonb_build_object('lengths', JSON_AGG(ROW(a.h, a.impacted_length))) as details,
                NOW(), NOW(),
                '#{layer.feature_class_name}' as feature_type,
                ogc_fid AS feature_id,
                #{scenario.id} AS scenario_id
        FROM (
            SELECT r.ogc_fid, alea as h, SUM(ST_length(St_Intersection(b.wkb_geometry,z.wkb_geometry))) AS impacted_length
            FROM #{road_parts.sql_table_with_schema} b
            JOIN #{layer.sql_table_with_schema} r ON b.numero=r.toponyme AND r.filter IN ('Autoroute','Départementale','Nationale')
            JOIN #{scenario.sql_table_with_schema} z ON  St_intersects(b.wkb_geometry,z.wkb_geometry) AND z.simplify=0
            AND b.pos_sol<>'1'
            AND alea IN ('Moyen','Fort')
            #{feature_ids ? " WHERE r.ogc_fid IN " + feature_ids.to_s.tr("[", "(").tr("]", ")") : ""}
            GROUP BY r.ogc_fid, alea
        ) a GROUP BY ogc_fid HAVING COUNT(*) >0
      }
    sql_update_roads = %(
        UPDATE projections.feature_threats t
        SET impact=jsonb_set(impact,'{roads}', road_impact::jsonb)
        FROM (
            SELECT  t.id,
                    json_build_object('total',COUNT(*), 'impacted', SUM(CASE WHEN tb.id IS NOT NULL THEN 1 ELSE 0 END)) AS road_impact
            FROM projections.feature_threats t
            JOIN #{layer.sql_table_with_schema} z ON t.feature_type='#{layer.feature_class_name}' AND t.feature_id = z.ogc_fid
            JOIN #{road_parts.sql_table_with_schema} b ON z.ogc_fid = b.#{layer.sql_table}_id
            LEFT JOIN projections.feature_threats tb ON tb.feature_type='#{road_parts.feature_class_name}' AND tb.feature_id=b.ogc_fid AND t.scenario_id=tb.scenario_id
            WHERE t.scenario_id = #{scenario.id}
            #{feature_ids ? " AND t.feature_id IN " + feature_ids.to_s.tr("[", "(").tr("]", ")") : ""}
            GROUP BY 1
        ) roads_summary
        WHERE roads_summary.id=t.id
      )
    begin
      execute_sql! sql
      execute_sql! sql_update_roads
    rescue StandardError => error
      Rails.logger.error error.message
    end
  end

  def evaluate_features organisation, scenario, force: false
    stakes = organisation.layers.stake
                         .where.not(geometry_type: "line") # to be reviewed
                         .where.not(name: DISTRICT_NAME)
                         .map { |l| l.child? ? l.parent : l }
                         .uniq
    buildings = organisation.layers.find_by name: BUILDING_NAME
    roads = organisation.layers.find_by name: ROAD_NAME
    stakes.each { |layer| evaluate_layer layer, scenario, buildings:, roads:, force: }
  end

  def evaluate_layer layer, scenario, buildings: nil, roads: nil, feature_ids: nil, force: false
    layers = layer.organisation.layers
    buildings ||= layers.find_by name: BUILDING_NAME
    roads ||= layers.find_by name: ROAD_NAME

    destroy_existing(scenario, layer, feature_ids:) if force
    return if threats_exists?(layer, scenario, feature_ids:)

    Rails.logger.info "Evaluating #{layer.feature_class_name} x #{scenario.name}"
    execute_sql! "SET statement_timeout TO '60min';"

    evaluated_layer = if layer.child?
                        layer.parent
                      else
                        layer
                      end

    sql_insert = %{
        INSERT INTO feature_threats(impact, created_at,updated_at, feature_type,feature_id,scenario_id)
        SELECT jsonb_build_object('areas', JSON_AGG(ROW(a.h, a.impacted_area))) as details,
                NOW(), NOW(),
                '#{evaluated_layer.feature_class_name}' as feature_type,
                ogc_fid AS feature_id,
                #{scenario.id} AS scenario_id
        FROM (
            SELECT b.ogc_fid, alea as h, SUM(ST_Area(St_Intersection(b.wkb_geometry,z.wkb_geometry)) / CASE WHEN St_area(b.wkb_geometry) = 0 THEN 1 ELSE St_area(b.wkb_geometry) END) AS impacted_area
            FROM #{evaluated_layer.sql_table_with_schema} b
            JOIN #{scenario.sql_table_with_schema} z ON St_intersects(b.wkb_geometry,z.wkb_geometry) AND z.simplify=0
            #{layer.child? ? " AND " + layer.parent_filter : ""}
            WHERE alea IN ('Moyen','Fort')
            GROUP BY b.ogc_fid, alea
        ) a
        #{feature_ids ? " WHERE a.ogc_fid IN " + feature_ids.to_s.tr("[", "(").tr("]", ")") : ""}
        GROUP BY ogc_fid HAVING COUNT(*) >0
      }
    sql_update_buildings = %(
        UPDATE projections.feature_threats t
        SET impact=jsonb_set(impact,'{buildings}', building_impact::jsonb)
        FROM (
            SELECT id, json_object_agg(building_type, json_build_object('total',total_buildings, 'impacted', impacted_buildings)) AS building_impact
            FROM (
                SELECT  t.id,
                        building_type,
                        COUNT(*) AS total_buildings,
                        SUM(CASE WHEN tb.id IS NOT NULL THEN 1 ELSE 0 END
                ) AS impacted_buildings
                FROM projections.feature_threats t
                JOIN #{evaluated_layer.sql_table_with_schema} z ON t.feature_type='#{evaluated_layer.feature_class_name}' AND t.feature_id = z.ogc_fid
                JOIN #{buildings.sql_table_with_schema} b ON ST_Contains(ST_Buffer(z.wkb_geometry,10), b.wkb_geometry)
                LEFT JOIN projections.feature_threats tb ON tb.feature_type='#{buildings.feature_class_name}' AND tb.feature_id=b.ogc_fid AND t.scenario_id=tb.scenario_id
                WHERE t.scenario_id = #{scenario.id}
                #{layer.child? ? " AND " + layer.parent_filter : ""}
                #{feature_ids ? " AND t.feature_id IN " + feature_ids.to_s.tr("[", "(").tr("]", ")") : ""}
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
            JOIN #{evaluated_layer.sql_table_with_schema} z ON t.feature_type='#{evaluated_layer.feature_class_name}' AND t.feature_id = z.ogc_fid
            JOIN #{roads.sql_table_with_schema} b ON ST_Contains(ST_Buffer(z.wkb_geometry,10), b.wkb_geometry)
            LEFT JOIN projections.feature_threats tb ON tb.feature_type='#{roads.feature_class_name}' AND tb.feature_id=b.ogc_fid AND t.scenario_id=tb.scenario_id
            WHERE t.scenario_id = #{scenario.id}
            #{layer.child? ? " AND " + layer.parent_filter : ""}
            #{feature_ids ? " AND t.feature_id IN " + feature_ids.to_s.tr("[", "(").tr("]", ")") : ""}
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
    end
  end

  def evaluate_districts organisation, scenario, feature_ids: nil, force: false
    layer = organisation.layers.stake.find_by name: DISTRICT_NAME
    buildings = organisation.layers.find_by name: BUILDING_NAME
    roads = organisation.layers.find_by name: ROAD_NAME

    destroy_existing(scenario, layer, feature_ids:) if force
    return if threats_exists?(layer, scenario, feature_ids:)

    Rails.logger.info "Evaluating #{layer.feature_class_name} x #{scenario.name}"
    execute_sql! "SET statement_timeout TO '60min';"

    sql_insert = %{
        INSERT INTO feature_threats(impact, created_at,updated_at, feature_type,feature_id,scenario_id)
        SELECT jsonb_set('{}','{buildings}', building_impact::jsonb) as details,
                NOW(), NOW(),
                '#{layer.feature_class_name}' as feature_type,
                ogc_fid AS feature_id,
                #{scenario.id} AS scenario_id
        FROM (
            SELECT ogc_fid, json_object_agg(building_type, json_build_object('total',total_buildings, 'impacted', impacted_buildings)) AS building_impact
            FROM (
                SELECT  z.ogc_fid,
                        building_type,
                        (SELECT COUNT(*) FROM
                          #{buildings.sql_table_with_schema} b2
                          WHERE ST_Contains(z.wkb_geometry, b2.wkb_geometry)
                          AND b2.building_type=b.building_type
                        ) AS total_buildings,
                        COUNT(*) AS impacted_buildings
                FROM #{layer.sql_table_with_schema} z
                JOIN #{buildings.sql_table_with_schema} b ON ST_Contains(z.wkb_geometry, b.wkb_geometry)
                JOIN projections.feature_threats tb ON tb.feature_type='#{buildings.feature_class_name}' AND tb.feature_id=b.ogc_fid AND tb.scenario_id=#{scenario.id}
                WHERE building_type IN ('skyscraper','group_housing','individual_housing')
                #{feature_ids ? " AND z.ogc_fid IN " + feature_ids.to_s.tr("[", "(").tr("]", ")") : ""}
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
        #{feature_ids ? " AND t.feature_id IN " + feature_ids.to_s.tr("[", "(").tr("]", ")") : ""}
      )

    sql_update_population = %(
        UPDATE projections.feature_threats t
        SET impact=jsonb_set(impact,'{population}', pop_impact::jsonb)
        FROM (
            SELECT  t.id,
                    json_build_object('population',ROUND(SUM(population)), 'men', ROUND(SUM(pop_men)), 'women', ROUND(SUM(pop_women)), 'children', ROUND(SUM(pop_children)),'elders',ROUND(SUM(pop_elders))) AS pop_impact
            FROM projections.feature_threats t
            JOIN #{layer.sql_table_with_schema} z ON t.feature_type='#{layer.feature_class_name}' AND t.feature_id = z.ogc_fid AND t.scenario_id = #{scenario.id}
            JOIN #{buildings.sql_table_with_schema} b ON ST_Contains(z.wkb_geometry, b.wkb_geometry)
            JOIN projections.feature_threats tb ON tb.feature_type='#{buildings.feature_class_name}' AND tb.feature_id=b.ogc_fid AND tb.scenario_id=#{scenario.id}
            GROUP BY 1
        ) pop_summary
        WHERE pop_summary.id=t.id
        #{feature_ids ? " AND t.feature_id IN " + feature_ids.to_s.tr("[", "(").tr("]", ")") : ""}
      )
    begin
      execute_sql! sql_insert
      execute_sql! sql_update_roads
      execute_sql! sql_update_population
    rescue StandardError => error
      Rails.logger.error error.message
    end
  end

  def evaluate_layer_all_scenarii layer, feature_ids: nil, force: false
    organisation = layer.organisation
    buildings = organisation.layers.find_by name: BUILDING_NAME
    roads = organisation.layers.find_by name: ROAD_NAME
    organisation.scenario.each do |scenario|
      case layer.name
        when BUILDING_NAME
          evaluate_buildings(organisation, scenario, force:)
        when ROAD_NAME
          evaluate_roads(organisation, scenario, force:)
        when MAJOR_ROAD_NAME
          evaluate_major_roads(organisation, scenario, force:)
        when DISTRICT_NAME
          evaluate_districts(organisation, scenario, feature_ids:, force:)
        else
          evaluate_layer layer, scenario, buildings:, roads:, feature_ids:, force:
      end
    end
  end

  def evaluate_scenario scenario, force: false
    organisation = scenario.organisation
    evaluate_buildings(organisation, scenario, force:)
    evaluate_roads(organisation, scenario, force:)
    evaluate_major_roads(organisation, scenario, force:)
    evaluate_features(organisation, scenario, force:)
    evaluate_districts organisation, scenario, force:
  end
end
