# frozen_string_literal: true

# Service to import zich result
module PopulationEstimatorService
  module_function

  POPULATION_NAME = "Recensement de la population"
  BUILDING_NAME = "Bâtiments"
  COLUMNS = {
    pop: "population",
    poph: "pop_men",
    popf: "pop_women",
    pop0014: "pop_children",
    pop65p: "pop_elders",
    popfr: "pop_native",
    popue: "pop_eu",
    pophorsue: "pop_non_eu"
  }
  HOME_COLUMN = "nb_logts"

  def estimate organisation, bounds
    buildings = organisation.layers.find_by name: BUILDING_NAME
    population = Organisation.public_org.layers.find_by name: POPULATION_NAME

    population.features.create_column_if_not_exists "home", "int"

    execute_sql! "SET statement_timeout TO '10min';"

    execute_sql! %(
      UPDATE
        #{population.sql_table_with_schema} r
      SET
      home = (
          SELECT
              SUM(
                  #{HOME_COLUMN} * public.St_area(
                      public.ST_Intersection(b.wkb_geometry, r.wkb_geometry)
                  ) / public.St_area(b.wkb_geometry)
              )
          FROM
              #{buildings.sql_table_with_schema} b
          WHERE
              public.ST_Intersects(b.wkb_geometry, r.wkb_geometry)
      ) WHERE St_contains((
                            SELECT wkb_geometry
                            FROM #{bounds.layer.sql_table_with_schema}
                            WHERE ogc_fid=#{bounds.ogc_fid}
                          ),r.wkb_geometry);
    )

    sql_select = []
    sql_update = []

    COLUMNS.each do |pop_column, buildings_column|
      buildings.features.create_column_if_not_exists buildings_column, "float"
      sql_select << "SUM(#{HOME_COLUMN} * #{pop_column} / home * weight) AS #{buildings_column}"
      sql_update << "#{buildings_column} = b4.#{buildings_column}"
    end
    execute_sql! %(
        UPDATE
          #{buildings.sql_table_with_schema} b
        SET
          #{sql_update.join ", "}
        FROM
          (
            SELECT ogc_fid, #{sql_select.join ", "}
            FROM
              (
                SELECT b2.ogc_fid, #{HOME_COLUMN}, #{COLUMNS.stringify_keys.keys.join ","},
                        public.St_area(
                          public.ST_Intersection(b2.wkb_geometry, r.wkb_geometry)
                      ) / public.St_area(b2.wkb_geometry) AS weight, home
                FROM
                  #{buildings.sql_table_with_schema} b2
                  JOIN #{population.sql_table_with_schema} r
                  ON public.ST_Intersects(b2.wkb_geometry, r.wkb_geometry) AND home > 0
              ) b3
              GROUP BY ogc_fid) b4
        WHERE b4.ogc_fid = b.ogc_fid
      )
  end
end
