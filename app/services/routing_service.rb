class RoutingService
  ROAD_NAME = "Tronçons de route".freeze

  def initialize organisation:
    @organisation = organisation
    @layer = organisation.layers.find_by name: ROAD_NAME
    return if @layer.nil? || !@layer.features.attribute_names.include?("filter")

    execute_sql! "SET statement_timeout TO '60min';"
    @schema = @layer.schema
    return if @schema.blank? || @layer.sql_table.blank?

    @source_table = @layer.sql_table
    @target_table = "graph_route"
    @vertice_table = "vertices"
  end

  def prepare_graph_table
    execute_sql! "DROP VIEW IF EXISTS #{@schema}.graph_route_drivable"
    execute_sql! "DROP TABLE IF EXISTS \"#{@schema}\".\"#{@target_table}\""
    execute_sql! <<~SQL
      CREATE TABLE "#{@schema}"."#{@target_table}" AS
      SELECT
        ogc_fid AS id,
        ST_Force2D((ST_Dump(wkb_geometry)).geom)::geometry(LineString, 3857) AS geom
      FROM "#{@schema}"."#{@source_table}"
      WHERE wkb_geometry IS NOT NULL
    SQL
  end

  def extract_vertices
    execute_sql! "DROP TABLE IF EXISTS \"#{@schema}\".\"#{@vertice_table}\""

    execute_sql! <<~SQL
      SELECT * INTO "#{@schema}"."#{@vertice_table}"
      FROM pgr_extractVertices(
        'SELECT id, geom FROM "#{@schema}"."#{@target_table}" ORDER BY id'
      )
    SQL

    execute_sql! "ALTER TABLE \"#{@schema}\".\"#{@vertice_table}\" ADD COLUMN geom_xy geometry(Point, 3857)"

    execute_sql! "UPDATE \"#{@schema}\".\"#{@vertice_table}\" SET geom_xy = ST_Force2D(geom)"
  end

  def add_source_target_columns
    execute_sql! <<~SQL
      ALTER TABLE #{@schema}.#{@target_table}
      ADD COLUMN source INTEGER;
    SQL
    execute_sql! <<~SQL
      ALTER TABLE #{@schema}.#{@target_table}
      ADD COLUMN target INTEGER;
    SQL
    execute_sql! <<~SQL
      ALTER TABLE #{@schema}.#{@target_table}
      ADD COLUMN x1 DOUBLE PRECISION;
    SQL
    execute_sql! <<~SQL
      ALTER TABLE #{@schema}.#{@target_table}
      ADD COLUMN y1 DOUBLE PRECISION;
    SQL
    execute_sql! <<~SQL
      ALTER TABLE #{@schema}.#{@target_table}
      ADD COLUMN x2 DOUBLE PRECISION;
    SQL
    execute_sql! <<~SQL
      ALTER TABLE #{@schema}.#{@target_table}
      ADD COLUMN y2 DOUBLE PRECISION;
    SQL

    execute_sql! <<~SQL
      UPDATE #{@schema}.#{@target_table} AS e
      SET source = v.id
      FROM #{@schema}.#{@vertice_table} AS v
      WHERE ST_X(ST_StartPoint(e.geom)) = ST_X(v.geom_xy)
        AND ST_Y(ST_StartPoint(e.geom)) = ST_Y(v.geom_xy)
    SQL

    execute_sql! <<~SQL
      UPDATE #{@schema}.#{@target_table} AS e
      SET target = v.id
      FROM #{@schema}.#{@vertice_table} AS v
      WHERE ST_X(ST_EndPoint(e.geom)) = ST_X(v.geom_xy)
        AND ST_Y(ST_EndPoint(e.geom)) = ST_Y(v.geom_xy)
    SQL
  end

  def add_cost_columns
    execute_sql! <<~SQL
      ALTER TABLE #{@schema}.#{@target_table}
      ADD COLUMN cost DOUBLE PRECISION,
      ADD COLUMN reverse_cost DOUBLE PRECISION
    SQL

    execute_sql! <<~SQL
      UPDATE #{@schema}.#{@target_table}
      SET cost = ST_Length(ST_Transform(geom, 4326)::geography),
          reverse_cost = ST_Length(ST_Transform(geom, 4326)::geography)
    SQL
  end

  def create_view_graph_route_drivable
    execute_sql! <<~SQL
      CREATE OR REPLACE VIEW #{@schema}.graph_route_drivable AS
      SELECT
        tr.ogc_fid as id,
        gr.source,
        gr.target,
        gr.cost,
        gr.reverse_cost,
        gr.geom AS wkb_geometry,
        tr.nature,
        tr.filter,
        tr.acces_vl,
        tr.sens
      FROM
        #{@schema}.#{@target_table} gr
      JOIN
        #{@schema}.#{@source_table} tr
      ON gr.id = tr.ogc_fid
      WHERE
        tr.nature::text NOT IN ('Chemin', 'Escalier', 'Sentier', 'Bac ou liaison maritime')
        AND tr.filter::text <> 'Piéton / Empierrée'
        AND tr.acces_vl::text NOT IN ('Physiquement impossible', 'Restreint aux ayants droit')
    SQL
  end

  def add_indexes
    execute_sql! <<~SQL
      CREATE INDEX IF NOT EXISTS graph_route_geom_idx
        ON #{@schema}.#{@target_table}
        USING GIST (geom)
    SQL

    execute_sql! <<~SQL
      CREATE INDEX IF NOT EXISTS troncons_geom_idx
        ON #{@schema}.#{@source_table}
        USING GIST (wkb_geometry)
    SQL
  end

  def prepare_routing_tables
    return if !@layer || !@schema

    prepare_graph_table
    extract_vertices
    add_source_target_columns
    add_cost_columns
    create_view_graph_route_drivable
    add_indexes
  end

  def self.find_path_from_coords organisation, start_lon, start_lat, end_lon, end_lat, matching_fids
    layer = organisation.layers.find_by name: ROAD_NAME
    return unless layer

    schema = layer.schema
    puts "", schema
    ids = matching_fids
          .map(&:to_s)
          .select { |id| id.match?(/\A\d+\z/) }
          .map(&:to_i)

    where_condition = ids.any? ? "AND id NOT IN (#{ids.join ","})" : ""

    start_geom = "ST_Transform(ST_SetSRID(ST_MakePoint(#{start_lon}, #{start_lat}), 4326), 3857)"
    end_geom   = "ST_Transform(ST_SetSRID(ST_MakePoint(#{end_lon}, #{end_lat}), 4326), 3857)"

    sql = <<~SQL
      WITH
      params AS (
        SELECT #{start_geom} AS start_geom, #{end_geom} AS end_geom
      ),

      route_edges AS (
        SELECT e.id, e.wkb_geometry
        FROM pgr_dijkstra(
          $$
          SELECT id, source, target, ST_Length(wkb_geometry) AS cost
          FROM #{schema}.graph_route_drivable
          WHERE TRUE #{where_condition}

          UNION ALL
          SELECT -3, -1, g.source,
                 ST_Length(ST_MakeLine(g.projected, v.geom_xy))
          FROM (
            SELECT source, ST_ClosestPoint(wkb_geometry, #{start_geom}) AS projected
            FROM #{schema}.graph_route_drivable
            WHERE TRUE #{where_condition}
            ORDER BY wkb_geometry <-> #{start_geom}
            LIMIT 1
          ) g
          JOIN #{schema}.vertices v ON v.id = g.source

          UNION ALL
          SELECT -4, -1, g.target,
                 ST_Length(ST_MakeLine(g.projected, v.geom_xy))
          FROM (
            SELECT target, ST_ClosestPoint(wkb_geometry, #{start_geom}) AS projected
            FROM #{schema}.graph_route_drivable
            WHERE TRUE #{where_condition}
            ORDER BY wkb_geometry <-> #{start_geom}
            LIMIT 1
          ) g
          JOIN #{schema}.vertices v ON v.id = g.target

          UNION ALL
          SELECT -5, g.source, -2,
                 ST_Length(ST_MakeLine(v.geom_xy, g.projected))
          FROM (
            SELECT source, ST_ClosestPoint(wkb_geometry, #{end_geom}) AS projected
            FROM #{schema}.graph_route_drivable
            WHERE TRUE #{where_condition}
            ORDER BY wkb_geometry <-> #{end_geom}
            LIMIT 1
          ) g
          JOIN #{schema}.vertices v ON v.id = g.source

          UNION ALL
          SELECT -6, g.target, -2,
                 ST_Length(ST_MakeLine(v.geom_xy, g.projected))
          FROM (
            SELECT target, ST_ClosestPoint(wkb_geometry, #{end_geom}) AS projected
            FROM #{schema}.graph_route_drivable
            WHERE TRUE #{where_condition}
            ORDER BY wkb_geometry <-> #{end_geom}
            LIMIT 1
          ) g
          JOIN #{schema}.vertices v ON v.id = g.target
          $$,
          -1, -2, directed := false
        ) AS path
        JOIN (
          SELECT id, wkb_geometry FROM #{schema}.graph_route_drivable
          WHERE TRUE #{where_condition}

          UNION ALL
          SELECT -3, ST_MakeLine(g.projected, v.geom_xy)
          FROM (
            SELECT source, ST_ClosestPoint(wkb_geometry, #{start_geom}) AS projected
            FROM #{schema}.graph_route_drivable
            WHERE TRUE #{where_condition}
            ORDER BY wkb_geometry <-> #{start_geom}
            LIMIT 1
          ) g
          JOIN #{schema}.vertices v ON v.id = g.source

          UNION ALL
          SELECT -4, ST_MakeLine(g.projected, v.geom_xy)
          FROM (
            SELECT target, ST_ClosestPoint(wkb_geometry, #{start_geom}) AS projected
            FROM #{schema}.graph_route_drivable
            WHERE TRUE #{where_condition}
            ORDER BY wkb_geometry <-> #{start_geom}
            LIMIT 1
          ) g
          JOIN #{schema}.vertices v ON v.id = g.target

          UNION ALL
          SELECT -5, ST_MakeLine(v.geom_xy, g.projected)
          FROM (
            SELECT source, ST_ClosestPoint(wkb_geometry, #{end_geom}) AS projected
            FROM #{schema}.graph_route_drivable
            WHERE TRUE #{where_condition}
            ORDER BY wkb_geometry <-> #{end_geom}
            LIMIT 1
          ) g
          JOIN #{schema}.vertices v ON v.id = g.source

          UNION ALL
          SELECT -6, ST_MakeLine(v.geom_xy, g.projected)
          FROM (
            SELECT target, ST_ClosestPoint(wkb_geometry, #{end_geom}) AS projected
            FROM #{schema}.graph_route_drivable
            WHERE TRUE #{where_condition}
            ORDER BY wkb_geometry <-> #{end_geom}
            LIMIT 1
          ) g
          JOIN #{schema}.vertices v ON v.id = g.target
        ) e ON path.edge = e.id
      )

      SELECT
        array_agg(route_edges.id ORDER BY route_edges.id) AS troncon_ids,
        ST_AsGeoJSON(ST_Transform(ST_LineMerge(ST_Union(route_edges.wkb_geometry)), 4326)) AS geojson
      FROM route_edges;
    SQL

    Rails.logger.debug "Final SQL: \n#{sql}"

    result = ActiveRecord::Base.connection.exec_query(sql).first

    {
      geojson: result&.dig("geojson"),
      troncon_ids: result&.dig("troncon_ids")
    }
  end

  def self.get_troncon_costs organisation, start_lon, start_lat, end_lon, end_lat
    layer = organisation.layers.find_by name: ROAD_NAME
    return unless layer

    schema = layer.schema
    matching_fids = []
    route_result = find_path_from_coords organisation, start_lon, start_lat, end_lon, end_lat, matching_fids
    troncon_ids_str = route_result[:troncon_ids] || ""
    troncon_ids = troncon_ids_str.split(",").map(&:strip).map(&:to_i)

    if troncon_ids.empty?
      return {
        geojson: route_result[:geojson],
        cost: []
      }
    end

    where_condition = "WHERE id IN (#{troncon_ids.join ","})"

    sql = <<~SQL
      SELECT id, ST_Length(wkb_geometry) AS cost
      FROM #{schema}.graph_route_drivable
      #{where_condition}
    SQL

    result = ActiveRecord::Base.connection.exec_query sql

    cost_map = result.each_with_object({}) { |row, hash| hash[row["id"].to_i] = row["cost"].to_f }

    costs = troncon_ids.map { |id| {id: id, cost: cost_map[id] || 10.0} }

    {
      geojson: route_result[:geojson],
      cost: costs
    }
  end

  private

  def execute_sql! sql
    ActiveRecord::Base.connection_pool.with_connection { |con| con.exec_query sql }
  end
end
