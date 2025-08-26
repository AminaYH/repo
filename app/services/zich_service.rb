# frozen_string_literal: true

# Service to import zich result

VIGICRUES_ATTRIBUTION = '<a href="https://www.vigicrues.gouv.fr/" target="_blank">Vigicrues</a>'

module ZichService
  module_function

  ZICH_ROOT = "/zich_data/"
  VIGICRUES_ROOT = "/var/s3/SEEDS/ZICH/VIGICRUES"
  FA_ICON = "water"
  GEOMETRY_TYPE = "fill"
  PAINT = {
    "fill-color":
      [
        "case",
        ["<", %w[get h_min], 50],
        "#94ecff",
        ["<", %w[get h_min], 100],
        "#6fb5e1",
        ["<", %w[get h_min], 150],
        "#4a7fc3",
        ["<", %w[get h_min], 200],
        "#2548a5",
        [">=", %w[get h_min], 200],
        "#001287",
        "transparent"
      ]
  }.freeze
  BDTOPO_PROJECTION = "EPSG:2154"
  WGS84_PROJECTION = "EPSG:4326"

  def import_zich organisation,
                  root = ZICH_ROOT,
                  station = nil,
                  parallel = 1,
                  name_transform_fn = nil,
                  from = nil,
                  only = nil
    layer_type = LayerType.find_by name: "scenario"
    layer_source = LayerSource.where(name: "TileMVT").first

    station_name = station.label if station
    station_height = station.altiref if station

    Parallel.each Dir.glob(["#{root}/**/*.shp", "#{root}/**/*.zip"]), in_processes: parallel do |data_path|
      Rails.logger.info "working on: #{data_path}..."
      filename = File.basename data_path
      name = filename.sub(".shp", "").sub(".zip", "")

      next if !from.nil? && (filename.to_f < from)

      Rails.logger.info "*************** " + name
      next if only && !(only.include? name)

      literal_name = if name_transform_fn
                       name_transform_fn.call name
                     elsif name.match?(/_r(\d+)_/)
                       "ZICH_r#{name.match(/_r(\d+)_/).captures[0]}"
                     elsif name.match?(/^\d[0-9\.]*/)
                       "ZICH_#{name.delete "."}00"
                     else
                       name
                     end

      # existing = organisation.layers.scenario.where name: literal_name
      # existing.destroy_all if existing.count.positive?

      fa_icon = FA_ICON
      geometry_type = GEOMETRY_TYPE
      paint = PAINT

      next if geometry_type.nil?

      groupped_in = if station
                      station.lbentvigic
                    else
                      data_path.sub(root, "").sub(filename, "").delete("/")
                    end
      literal_name = groupped_in + " " + literal_name unless groupped_in.empty?

      # next if name == "BATIMENT" # Temporarily skip batiment, it is huge
      if filename.ends_with? ".shp"
        filemask = File.basename File.basename(data_path), ".shp"
        zfpath = Rails.root.join "/tmp", "#{name}.zip"

        Zip::File.open zfpath, Zip::File::CREATE do |zipfile|
          Dir.glob "#{File.dirname data_path}/#{filemask}.*" do |tozip|
            zipfile.add File.basename(tozip), tozip
          rescue Zip::EntryExistsError
            Rails.logger.debug "Attempt to double add #{tozip}"
          end
        end
      else
        zfpath = data_path
      end
      file_io = File.open zfpath, "r"

      layer = Layer.new(
        name: literal_name,
        organisation:,
        layer_type:,
        layer_source:,
        geometry_type:,
        is_imported: true,
        projection: BDTOPO_PROJECTION,
        source_url: nil,
        fa_icon:,
        is_visible_by_default: true,
        force_sync_jobs: true,
        schema: organisation.workspace,
        workspace: organisation.workspace,
        skip_geoserver_management: true,
        paint:,
        groupped_in:,
        encoding: "LATIN1"
      )
      layer.shapefile.attach io: file_io, filename: "#{name}.zip"
      layer.save!

      begin
        layer.wait_for_import_done 60 * 3
      rescue StandardError
        next
      end

      sleep 2 # Wait for layer to be imported, including its icon
      station_level = (name.to_f - station_height).round(2) if name.match?(/^\d[\d\.]*/)

      if station_name.present? && station_level
        layer.update name: "#{station_level} m à #{station_name}"
      elsif name.match?(/_r(\d+)_/)
        layer.update name: "Scénario r#{name.match(/_r(\d+)_/).captures[0]}"
      end
      name = name_transform_fn.call name if name_transform_fn
      station_level = (name.to_f / 1000).round(2) if name.match?(/^\d[\d\.]*/)
      layer.update reference: station if station
      layer.update reference_level: station_level if station_level

      file_io.close

      File.delete zfpath if filename.ends_with? ".shp"

      execute_sql! "SET statement_timeout TO '10min';"
      table = layer.sql_table_with_schema
      execute_sql! "ALTER TABLE #{table} ADD COLUMN IF NOT EXISTS h_min int"
      execute_sql! "ALTER TABLE #{table} ADD COLUMN IF NOT EXISTS h_max int"
      execute_sql! "ALTER TABLE #{table} ADD COLUMN IF NOT EXISTS simplify int DEFAULT 0"
      execute_sql! "DELETE FROM #{table} WHERE cd_typezon IS NULL" if layer.features.column_names.include? "cd_typezon"
      if layer.features.column_names.include? "h_class"
        execute_sql! %(DELETE FROM #{table} WHERE h_class=1)
        execute_sql! %(
          UPDATE #{table}
          SET h_max = CASE
            WHEN h_class=1 THEN 0
            WHEN h_class=2 THEN 10
            WHEN h_class=3 THEN 20
            WHEN h_class=4 THEN 30
            WHEN h_class=5 THEN 40
            WHEN h_class=6 THEN 50
            WHEN h_class=7 THEN 100
            WHEN h_class=8 THEN 150
            WHEN h_class=9 THEN 200
            WHEN h_class=10 THEN 999999
            WHEN h_class=41 THEN 100
            WHEN h_class=42 THEN 200
            WHEN h_class=43 THEN 999999
            WHEN h_class=51 THEN 50
            WHEN h_class=52 THEN 100
            WHEN h_class=53 THEN 200
            WHEN h_class=54 THEN 999999
          END,
          h_min = CASE
            WHEN h_class=1 THEN -999999
            WHEN h_class=2 THEN 0
            WHEN h_class=3 THEN 10
            WHEN h_class=4 THEN 20
            WHEN h_class=5 THEN 30
            WHEN h_class=6 THEN 40
            WHEN h_class=7 THEN 50
            WHEN h_class=8 THEN 100
            WHEN h_class=9 THEN 150
            WHEN h_class=10 THEN 200
            WHEN h_class=41 THEN 0
            WHEN h_class=42 THEN 100
            WHEN h_class=43 THEN 200
            WHEN h_class=51 THEN 0
            WHEN h_class=52 THEN 50
            WHEN h_class=53 THEN 100
            WHEN h_class=54 THEN 200
          END
        )
      elsif layer.features.column_names.include? "ht_min"
        execute_sql! "UPDATE #{table} SET  h_min = CAST(ht_min as float)*100, h_max=CAST(ht_max as float)*100"
      elsif layer.features.column_names.include? "haut_min"
        execute_sql! "UPDATE #{table} SET  h_min = CAST(haut_min as float)*100, h_max=CAST(haut_max as float)*100"
      elsif layer.features.column_names.include? "HauteurMin"
        execute_sql! "UPDATE #{table} SET  h_min = CAST(HauteurMin as float)/10, h_max=CAST(HauteurMax as float)/10"
      elsif layer.features.column_names.include? "hauteurmin"
        execute_sql! "UPDATE #{table} SET  h_min = CAST(hauteurmin as float)/10, h_max=CAST(hauteurmax as float)/10"
      elsif layer.features.column_names.include? "valeur min"
        execute_sql! "UPDATE #{table} SET  h_min = CAST(\"valeur min\" as float)*100, h_max=CAST(\"valeur max\" as float)*100"
      else
        execute_sql! "UPDATE #{table} SET  h_min = 0, h_max=999999"
      end
      execute_sql! %(INSERT INTO #{table}(wkb_geometry,h_min,h_max,simplify) SELECT ST_Simplify(wkb_geometry,2.5) AS wkb_geometry, h_min,h_max, 2 AS simplify FROM #{table})
      execute_sql! %(INSERT INTO #{table}(wkb_geometry,h_min,h_max,simplify) SELECT ST_Simplify(wkb_geometry,5) AS wkb_geometry, h_min,h_max, 5 AS simplify FROM #{table} WHERE simplify=2)
      execute_sql! %(INSERT INTO #{table}(wkb_geometry,h_min,h_max,simplify) SELECT ST_Simplify(wkb_geometry,10) AS wkb_geometry, h_min,h_max, 10 AS simplify FROM #{table} WHERE simplify=5)
      execute_sql! %(INSERT INTO #{table}(wkb_geometry,h_min,h_max,simplify) SELECT ST_CollectionExtract(ST_Simplify(ST_Multi(ST_Union(ST_MakeValid(wkb_geometry))),20)) AS wkb_geometry, h_min,h_max, 20 AS simplify FROM #{table} WHERE simplify=10 GROUP BY h_min,h_max)
      execute_sql! %(INSERT INTO #{table}(wkb_geometry,h_min,h_max,simplify) SELECT ST_CollectionExtract(ST_Simplify(ST_Multi(ST_Union(ST_MakeValid(wkb_geometry))),40)) AS wkb_geometry, h_min,h_max, 40 AS simplify FROM #{table} WHERE simplify=10 GROUP BY h_min,h_max)
      execute_sql! "CREATE INDEX #{layer.sql_table}_simple_index ON #{layer.sql_table_with_schema} USING btree (simplify)"
    end
  end

  def import_zich_vigicrues organisation
    layer_type = LayerType.scenario
    layer_source = LayerSource.where(name: "TileMVT").first
    fa_icon = FA_ICON
    geometry_type = GEOMETRY_TYPE
    paint = PAINT

    stations = organisation.references.first.features

    cnt_stations = 0
    layers = []
    stations.each do |station|
      filename = station.cdstationh + ".xml"
      vigicrues_path = Rails.root.join VIGICRUES_ROOT, filename
      next unless File.exist? vigicrues_path

      cnt_stations += 1
      base_layer = Layer.new(
        name: station.cdstationh,
        organisation:,
        layer_type:,
        layer_source:,
        geometry_type:,
        is_imported: true,
        fa_icon:,
        is_visible_by_default: true,
        force_sync_jobs: true,
        projection: WGS84_PROJECTION,
        schema: organisation.workspace,
        workspace: organisation.workspace,
        skip_geoserver_management: true,
        paint:,
        groupped_in: station.lbstationh,
        encoding: "LATIN1"
      )
      File.open vigicrues_path, "r" do |file_io|
        base_layer.shapefile.attach(io: file_io, filename:)
        base_layer.save!
      end
      begin
        base_layer.wait_for_import_done 20
      rescue StandardError
        next
      end
      table = base_layer.sql_table_with_schema
      sql = %(
          ALTER TABLE #{table}
          RENAME COLUMN the_geom TO wkb_geometry
      )
      execute_sql! sql

      sql = %(
          CREATE INDEX idx_#{base_layer.sql_table}
          ON #{table}
          USING gist (wkb_geometry)
      )
      execute_sql! sql
      execute_sql! "ALTER TABLE #{table} ADD COLUMN IF NOT EXISTS h_min int"
      execute_sql! "ALTER TABLE #{table} ADD COLUMN IF NOT EXISTS h_max int"
      execute_sql! "ALTER TABLE #{table} ADD COLUMN IF NOT EXISTS simplify int DEFAULT 0"
      base_layer.features.attribute_names.excluding(
        "ogc_fid",
        "wkb_geometry",
        "hauteurmin",
        "hauteurmax",
        "hauteurstation"
      ).each do |c|
        execute_sql! "ALTER TABLE #{table} ALTER COLUMN #{c} DROP NOT NULL"
      end
      execute_sql! "UPDATE #{table} SET  h_min = CAST(hauteurmin as float)/10, h_max=CAST(hauteurmax as float)/10"
      execute_sql! %(INSERT INTO #{table}(wkb_geometry,h_min,h_max,hauteurstation,simplify) SELECT ST_Simplify(wkb_geometry,2.5) AS wkb_geometry, h_min,h_max,hauteurstation, 2 AS simplify FROM #{table})
      execute_sql! %(INSERT INTO #{table}(wkb_geometry,h_min,h_max,hauteurstation,simplify) SELECT ST_Simplify(wkb_geometry,5) AS wkb_geometry, h_min,h_max,hauteurstation, 5 AS simplify FROM #{table} WHERE simplify=2)
      execute_sql! %(INSERT INTO #{table}(wkb_geometry,h_min,h_max,hauteurstation,simplify) SELECT ST_Simplify(wkb_geometry,10) AS wkb_geometry, h_min,h_max,hauteurstation, 10 AS simplify FROM #{table} WHERE simplify=5)
      execute_sql! %(INSERT INTO #{table}(wkb_geometry,h_min,h_max,hauteurstation,simplify) SELECT ST_CollectionExtract(ST_Simplify(ST_Multi(ST_Union(ST_MakeValid(wkb_geometry))),20)) AS wkb_geometry, h_min,h_max,hauteurstation, 20 AS simplify FROM #{table} WHERE simplify=10 GROUP BY h_min,h_max,hauteurstation)
      execute_sql! %(INSERT INTO #{table}(wkb_geometry,h_min,h_max,hauteurstation,simplify) SELECT ST_CollectionExtract(ST_Simplify(ST_Multi(ST_Union(ST_MakeValid(wkb_geometry))),40)) AS wkb_geometry, h_min,h_max,hauteurstation, 40 AS simplify FROM #{table} WHERE simplify=10 GROUP BY h_min,h_max,hauteurstation)
      execute_sql! "CREATE INDEX #{base_layer.sql_table}_simple_index ON #{table} USING btree (simplify)"

      heights = base_layer.features.distinct.pluck :hauteurstation
      heights.each do |height|
        reference_level = height / 1000.0
        name = "#{reference_level} m à #{station.lbentvigic}"
        Rails.logger.info "************ extracting #{name}"
        layer = Layer.create(
          name:,
          organisation:,
          layer_type:,
          layer_source:,
          geometry_type:,
          is_imported: true,
          fa_icon:,
          is_visible_by_default: true,
          projection: WGS84_PROJECTION,
          schema: organisation.workspace,
          workspace: organisation.workspace,
          skip_geoserver_management: true,
          paint:,
          groupped_in: station.lbstationh,
          reference: station,
          reference_level:,
          attributions: VIGICRUES_ATTRIBUTION
        )
        sql = %(
          SELECT a.* INTO #{layer.sql_table_with_schema}
          FROM #{table} a WHERE hauteurstation=#{height}
        )
        execute_sql! sql
        layers.push layer
      end

      base_layer.destroy
    end
    LayerManager.refresh_tegola_scenario organisation.workspace
    return unless cnt_stations == 1

    layers.each { |l| l.update groupped_in: nil }
  end
end
