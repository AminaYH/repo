module BdtopoService
  module_function

  BDTOPO_PROJECTION = "EPSG:2154"
  BDTOPO_CONFIG = "db/seeds/fr/bdtopo.json"
  BDTOPO_CATEGORIES = "db/seeds/fr/bdtopo.csv"
  IGN_ATTRIBUTIONS = '<a href="https://www.ign.fr/" target="_blank">IGN</a>'
  SEED_ROOT = "/var/s3/SEEDS/"
  BDTOPO_URL = "https://geoservices.ign.fr/bdtopo".freeze
  
  def download_epci id, data_root: nil
    p data_root
    dpts = Organisation.public_org.layers.find_by(name: "Départements").features.where("ogc_fid IN (SELECT d.ogc_fid FROM #{Organisation.public_org.layers.find_by(name: "Départements").sql_table_with_schema} d JOIN #{Organisation.public_org.layers.find_by(name: "EPCI").sql_table_with_schema} e ON St_area(ST_Intersection(e.wkb_geometry,d.wkb_geometry))>1000 AND e.ogc_fid='#{id}')").pluck(:insee_dep).uniq
    raise StandardError("Cross-departement EPCI not supported yet") if dpts.length > 1
    
    download_departement(dpts[0], data_root:)
  end
  
  def download_departement insee_number, data_root: nil
    data_root ||= File.join SEED_ROOT, insee_number.to_s

    body = URI.open(BDTOPO_URL) { |data| data.read }
    regexp = "https://data.geopf.fr/telechargement/download/BDTOPO/BDTOPO_3-4_TOUSTHEMES_SHP_LAMB93_D#{insee_number.to_s.rjust 3,
                                                                                                                               "0"}.*.7z\">"
    matches = body.match regexp
    fail StandardError("URL non trouver dans BDTOPO pour #{insee_number}") unless matches

    url = matches[0].sub "\">", ""

    dest = File.join data_root, File.basename(url)
    Rails.logger.info "Start download #{url}"
    download_public_file_to_local url, dest
    Rails.logger.info "Download completed #{dest}"

    layers_conf = JSON.parse File.read(BDTOPO_CONFIG)
    Rails.logger.info "Extracting #{dest} to #{data_root}"
    File.open(dest, "rb") do |file|
      SevenZipRuby::Reader.open(file) do |szr|
        bdtopo_files = szr.entries.select{ |i| i.file? && layers_conf.keys.find{|k| File.basename(i.path).starts_with?(k)} }
        szr.extract(bdtopo_files, data_root)
      end
    end

    File.delete(dest)
  end

  def import_bd_topo_files data_root, organisation, only, skip, parallel, bounds
    iris = Organisation.public_org.layers.find_by name: "IRIS"

    layers_conf = JSON.parse File.read(BDTOPO_CONFIG)
    layer_source = LayerSource.where(name: "TileMVT").first
    child_layer_src = LayerSource.find_by name: "Child layer"
    schema = organisation.workspace

    Parallel.each Dir.glob("#{data_root}/**/*.shp"), in_processes: parallel do |data_path|
      Rails.logger.info "working on: #{data_path}..."
      filename = File.basename data_path
      name = File.basename filename, ".shp"

      next if only && !only.include?(name)
      next if skip && skip.include?(name)

      layer_conf = layers_conf[name]
      next if layer_conf.nil?

      fa_icon = layer_conf["icon"]
      label_format = layer_conf["label_format"]
      literal_name = layer_conf["name"]
      geometry_type = layer_conf["geometry_type"]
      groupped_in = layer_conf["groupped_in"]
      group_options = layer_conf["group_options"]
      paint = layer_conf["paint"] or {}

      zfpath = Rails.root.join "/tmp", "#{name}.zip"

      layer_type = LayerType.find_by name: layer_conf["type"]
      Zip::File.open zfpath, Zip::File::CREATE do |zipfile|
        Dir.glob "#{File.dirname data_path}/#{name}.*" do |tozip|
          zipfile.add File.basename(tozip), tozip
        rescue Zip::EntryExistsError
          Rails.logger.debug "Attempt to double add #{tozip}"
        end

        if layer_conf["include"].present?
          layer_conf["include"].each do |additional|
            Dir.glob "#{File.dirname data_path}/#{additional}.*" do |tozip|
              zipfile.add "_" + File.basename(tozip), tozip
            rescue Zip::EntryExistsError
              Rails.logger.debug "Attempt to double add #{tozip}"
            end
          end
        end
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
        attributions: IGN_ATTRIBUTIONS,
        fa_icon:,
        is_visible_by_default: layer_conf["type"] != "static",
        force_sync_jobs: true,
        schema:,
        workspace: schema,
        skip_geoserver_management: true,
        paint:,
        label_format:,
        groupped_in:,
        group_options:
      )
      layer.shapefile.attach io: file_io, filename: "#{name}.zip"
      layer.save!

      # --------------------------------
      # Wait for layers to be imported
      # --------------------------------
      layer.wait_for_import_done 60 * 10
      # layer.save
      sleep 2 # Wait for layer to be imported, including its icon

      file_io.close
      File.delete zfpath

      layer.features.destroy_outside! bounds if bounds
      layer.features.generate_column "commune", iris, "nom_com"

      if layer_conf["post_import"]
        Array(layer_conf["post_import"]).each do |instruction|
          column_name = instruction.split("=")[0].strip
          layer.features.create_column_if_not_exists column_name, "varchar"
          execute_sql! %(
              UPDATE #{layer.sql_table_with_schema} p
              SET #{instruction}
            )
        end
      end

      layer.features.tag_categories BDTOPO_CATEGORIES if layer_conf["tag_categories"]

      if layer_conf["features"]
        layer_conf["features"].each do |ft|
          ft["column_name"] = ft["attribute_name"]
          ft["suspend_tegola_update"] = true
          layer.skip_importing_file = true
          layer.feature_public_displays.create! ft
        end
        # LayerManager.refresh_tegola layer
      end

      if layer_conf["derive"]
        layer_conf["derive"].each do |derived_layer_conf|
          layer_type = LayerType.find_by name: derived_layer_conf["type"]
          fa_icon = derived_layer_conf["icon"]
          literal_name = derived_layer_conf["name"]
          geometry_type = derived_layer_conf["geometry_type"]
          groupped_in = derived_layer_conf["groupped_in"]
          group_options = derived_layer_conf["group_options"]
          paint = derived_layer_conf["paint"] or {}
          label_format = derived_layer_conf["label_format"]

          derived_layer = Layer.create!(
            name: literal_name,
            organisation:,
            layer_type:,
            layer_source:,
            geometry_type:,
            is_imported: true,
            projection: BDTOPO_PROJECTION,
            source_url: BDTOPO_URL,
            fa_icon:,
            is_visible_by_default: true,
            schema:,
            workspace: schema,
            skip_geoserver_management: true,
            paint:,
            label_format:,
            groupped_in:,
            group_options:
          )

          derived_layer_conf["operations"].each_with_index do |op, idx|
            columns = op["columns"]
            where = op["where"]
            groupped_by = op["groupped_by"]

            sql = ""
            sql += "INSERT INTO  #{derived_layer.sql_table_with_schema}" if idx.positive?

            sql += if groupped_by
                     " SELECT MIN(ogc_fid) as ogc_fid, #{derived_layer.id} as layer_id,#{columns}, ST_union(wkb_geometry) as wkb_geometry"
                   else
                     " SELECT ogc_fid, #{derived_layer.id} as layer_id,#{columns}, wkb_geometry"
                   end
            sql += " INTO  #{derived_layer.sql_table_with_schema}" if idx.zero?
            sql += " FROM #{layer.sql_table_with_schema}"
            sql += " WHERE #{where}" if where
            sql += " GROUP BY #{groupped_by}" if groupped_by
            execute_sql! sql

            next unless groupped_by

            execute_sql! "ALTER TABLE #{layer.sql_table_with_schema} DROP COLUMN IF EXISTS #{derived_layer.sql_table}_id;"
            execute_sql! "ALTER TABLE #{layer.sql_table_with_schema} ADD COLUMN #{derived_layer.sql_table}_id BIGINT;"

            gp_condition = groupped_by.split(",").each.map { |gp| "b.#{gp.strip}=a.#{gp.strip}" }
                                      .join " AND "

            execute_sql! %(UPDATE #{layer.sql_table_with_schema} t
                              SET #{derived_layer.sql_table}_id=derived_id
                              FROM (
                                SELECT ogc_fid, #{columns} FROM #{layer.sql_table_with_schema}
                              ) b
                              JOIN (
                                SELECT #{columns}, MIN(ogc_fid) AS derived_id
                                FROM #{layer.sql_table_with_schema}
                                GROUP BY #{groupped_by}
                              ) a ON #{gp_condition}
                              WHERE  t.ogc_fid=b.ogc_fid
            )
            execute_sql! %(
              CREATE INDEX #{layer.sql_table}_#{derived_layer.sql_table}_id
              ON #{layer.sql_table_with_schema} (#{derived_layer.sql_table}_id)
            )
          end

          derived_layer.features.destroy_outside! bounds if bounds
          derived_layer.features.add_center_and_bounds

          next unless derived_layer_conf["features"]

          derived_layer_conf["features"].each do |ft|
            ft["column_name"] = ft["attribute_name"]
            ft["suspend_tegola_update"] = true
            derived_layer.feature_public_displays.create! ft
          end
        end
      end

      next if layer_conf["children"].nil?

      layer_conf["children"].each do |child_layer_conf|
        layer_type = LayerType.find_by name: child_layer_conf["type"]
        fa_icon = child_layer_conf["icon"]
        literal_name = child_layer_conf["name"]
        geometry_type = child_layer_conf["geometry_type"]
        parent_filter = child_layer_conf["parent_filter"]
        groupped_in = child_layer_conf["groupped_in"]
        group_options = child_layer_conf["group_options"]
        if layer_conf["tag_categories"]
          group_options = layer.features.where(parent_filter).distinct.pluck("filter").map do |f|
            {name: f, filter: "filter='#{f}'"}
          end
        end
        paint = child_layer_conf["paint"] or {}
        label_format = child_layer_conf["label_format"]

        child_layer = Layer.create!(
          name: literal_name,
          organisation:,
          original_layer: layer,
          parent_filter:,
          layer_type:,
          layer_source: child_layer_src,
          geometry_type:,
          is_imported: false,
          projection: BDTOPO_PROJECTION,
          source_url: BDTOPO_URL,
          fa_icon:,
          is_visible_by_default: true,
          schema:,
          workspace: schema,
          skip_geoserver_management: true,
          paint:,
          label_format:,
          groupped_in:,
          group_options:
        )

        if child_layer_conf["features"]

          child_layer_conf["features"].each do |ft|
            ft["column_name"] = ft["attribute_name"]
            ft["suspend_tegola_update"] = true
            child_layer.feature_public_displays.create! ft
          end
        elsif layer_conf["tag_categories"]
          child_layer.feature_public_displays.create!(
            public_name: "Nom",
            attribute_name: "toponyme",
            column_name: "toponyme",
            searchable: true
          )
          child_layer.feature_public_displays.create!(
            public_name: "Catégorie",
            attribute_name: "child_layer",
            column_name: "child_layer"
          )
          child_layer.feature_public_displays.create!(
            public_name: "Nature",
            attribute_name: "filter",
            column_name: "filter",
            searchable: true
          )
          child_layer.feature_public_displays.create!(
            public_name: "Commune",
            attribute_name: "commune",
            column_name: "commune",
            searchable: true
          )
        end
      end
    end
  end

end
