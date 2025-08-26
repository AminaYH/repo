module LayerSeedService
  module_function

  BDTOPO_PROJECTION = "EPSG:2154".freeze

  VALID_LAYER_ATTRIBUTES = %w[
    name
    organisation
    original_layer
    parent_filter
    layer_type
    layer_source
    geometry_type
    is_imported
    projection
    attributions
    fa_icon
    is_visible_by_default
    force_sync_jobs
    schema
    workspace
    skip_geoserver_management
    paint
    label_format
    groupped_in
    group_options
  ].freeze

  def import_thirdparty_files data_root, data_settings, projection, organisation, parallel, epci
    layer_source = LayerSource.where(name: "TileMVT").first

    iris = Organisation.public_org.layers.find_by name: "IRIS"

    layers_conf = JSON.parse File.read(data_settings)

    Parallel.each Dir.glob("#{data_root}/**/*.shp"), in_processes: parallel do |data_path|
      Rails.logger.info "working on: #{data_path}..."
      filename = File.basename data_path
      name = File.basename filename, ".shp"

      layer_conf = layers_conf[name]
      next if layer_conf.nil?

      layer_conf["layer_type"] = LayerType.find_by name: layer_conf["type"]
      layer_conf["layer_source"] = layer_source
      layer_conf["projection"] ||= projection || BDTOPO_PROJECTION
      layer_conf["paint"] ||= {}
      layer_conf["organisation"] = organisation
      layer_conf["is_imported"] = true

      zfpath = Rails.root.join "/tmp", "#{name}.zip"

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

      layer = Layer.new layer_attributes(layer_conf)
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

      layer.features.destroy_outside! epci if epci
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

      if layer_conf["features"]

        layer_conf["features"].each do |ft|
          ft["column_name"] = ft["attribute_name"]
          ft["suspend_tegola_update"] = true
          layer.skip_importing_file = true
          layer.feature_public_displays.create! ft
        end
      end

      if layer_conf["derive"]
        layer_conf["derive"].each { |derived_layer_conf| derived_layer derived_layer_conf, layer, organisation }
      end

      next if layer_conf["children"].nil?

      layer_conf["children"].each do |child_layer_conf|
        child_layer child_layer_conf, layer, organisation, categorical: layer_conf["tag_categories"]
      end
    end
  end

  def derived_layer layer_conf, parent, organisation
    layer_conf["original_layer"] = parent
    layer_conf["layer_type"] = LayerType.find_by name: layer_conf["type"]
    layer_conf["layer_source"] = LayerSource.find_by name: "Derived layer"
    layer_conf["projection"] ||= BDTOPO_PROJECTION
    layer_conf["paint"] ||= {}
    layer_conf["organisation"] = organisation
    layer_conf["schema"] = organisation.workspace
    layer_conf["workspace"] = organisation.workspace
    layer_conf["is_imported"] = true

    derived_layer = Layer.create! layer_attributes(layer_conf)

    layer_conf["operations"].each_with_index do |op, idx|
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
      sql += " FROM #{parent.sql_table_with_schema}"
      sql += " WHERE #{where}" if where
      sql += " GROUP BY #{groupped_by}" if groupped_by
      execute_sql! sql

      next unless groupped_by

      execute_sql! "ALTER TABLE #{parent.sql_table_with_schema} DROP COLUMN IF EXISTS #{derived_layer.sql_table}_id;"
      execute_sql! "ALTER TABLE #{parent.sql_table_with_schema} ADD COLUMN #{derived_layer.sql_table}_id BIGINT;"

      gp_condition = groupped_by.split(",").each.map { |gp| "b.#{gp.strip}=a.#{gp.strip}" }
                                .join " AND "

      execute_sql! %(UPDATE #{parent.sql_table_with_schema} t
                        SET #{derived_layer.sql_table}_id=derived_id
                        FROM (
                          SELECT ogc_fid, #{columns} FROM #{parent.sql_table_with_schema}
                        ) b
                        JOIN (
                          SELECT #{columns}, MIN(ogc_fid) AS derived_id
                          FROM #{parent.sql_table_with_schema}
                          GROUP BY #{groupped_by}
                        ) a ON #{gp_condition}
                        WHERE  t.ogc_fid=b.ogc_fid
      )
      execute_sql! %(
        CREATE INDEX #{parent.sql_table}_#{derived_layer.sql_table}_id
        ON #{parent.sql_table_with_schema} (#{derived_layer.sql_table}_id)
      )
    end

    # derived_layer.features.destroy_outside! epci if epci
    derived_layer.features.add_center_and_bounds

    return unless layer_conf["features"]

    layer_conf["features"].each do |ft|
      ft["column_name"] = ft["attribute_name"]
      ft["suspend_tegola_update"] = true
      derived_layer.feature_public_displays.create! ft
    end
  end

  def child_layer layer_conf, parent, organisation, categorical: false
    layer_conf["original_layer"] = parent
    layer_conf["layer_type"] = LayerType.find_by name: layer_conf["type"]
    layer_conf["layer_source"] = LayerSource.find_by name: "Child layer"
    layer_conf["projection"] ||= BDTOPO_PROJECTION
    layer_conf["paint"] ||= {}
    layer_conf["organisation"] = organisation
    layer_conf["schema"] = organisation.workspace
    layer_conf["workspace"] = organisation.workspace
    layer_conf["is_imported"] = false
    if categorical
      layer_conf["group_options"] = layer.features.where(parent_filter).distinct.pluck("filter").map do |f|
        {name: f, filter: "filter='#{f}'"}
      end
    end

    child_layer = Layer.create! layer_attributes(layer_conf)

    if layer_conf["features"]

      layer_conf["features"].each do |ft|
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

  def layer_attributes layer_conf
    layer_conf.select { |k, _| VALID_LAYER_ATTRIBUTES.include? k }
  end
end
