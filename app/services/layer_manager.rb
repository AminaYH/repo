# frozen_string_literal: true

require "rest-client"

# Service communication with layer-importer
class LayerManager
  VERSION = "v1"
  REQUIRED_ATTRIBUTES = %i[name sql_table workspace schema locale].freeze
  IMPORT_PARAMS = %i[schema sql_table file projection encoding].freeze

  # Returns the URL to the layer's shapefile importer API
  BASE_URL = "#{Settings.layer_importer_url}/#{VERSION}/layers".freeze
  # https://spatialreference.org/ref/?search=ignf
  EPSG_ALTERNATIVES = {"IGNF:LAMB93": "EPSG:2154"}.freeze

  MAX_INTERVALS_PER_LAYER = 12
  def self.refresh_tegola_workspace workspace, soft: false
    ret = []
    Organisation.find_by(workspace:).maps.each do |map_model|
      map_model.layers.where.not(layer_type: LayerType.scenario).find_each do |layer|
        ret << refresh_tegola(layer, map_model:, soft:)
      end
    end
    ret.push refresh_tegola_scenario(workspace, soft:) unless workspace == "public"
    ret.flatten.compact
  end

  def self.refresh_tegola layer, workspace: nil, map_model: nil, verbose: false, soft: false
    ret = []
    layer = Layer.includes(%i[original_layer feature_public_displays layer_source]).find(layer.id)
    workspace ||= layer.workspace

    return refresh_tegola_scenario(layer.workspace, soft:) if layer.scenario?

    layer.maps.each { |map| refresh_tegola(layer, map_model: map, verbose:, soft:) } unless map_model
    unless layer.original_layer.nil? || layer.derived?
      return refresh_tegola(layer.original_layer, workspace:, map_model:, verbose:, soft:)
    end
    return unless layer.is_imported

    provider_name = "#{workspace}#{map_model.nil? ? "" : ("-" + map_model.slug)}-#{layer.sql_table.tr "_", "-"}"
    provider = {
      name: provider_name,
      type: "mvt_postgis",
      uri: "postgres://${POSTGRES_USER}:${POSTGRES_PASSWORD}@${POSTGRES_HOST}:${POSTGRES_PORT}/${POSTGRES_DB}?sslmode=${TEGOLA_POSTGIS_SSL}&pool_max_conns=5",
      srid: 3857,
      layers: []
    }

    map = {name: provider_name, center: [0.0, 0.0, 10.0], layers: []}

    unless provider[:layers].find { |p| p[:name] == layer.layers }
      provider[:layers].push build_tegola_provider layer
      map[:layers].push build_tegola_layer layer, provider_name
    end
    if layer.derived? && !provider[:layers].find { |p| p[:name] == layer.parent.layers }
      provider[:layers].push build_tegola_provider layer.parent,
                                                   impacted_only: true,
                                                   req_columns: [layer.sql_table + "_id"]
      map[:layers].push build_tegola_layer layer.parent, provider_name, zoom_level: layer.zoom_level
    end

    contents = {providers: [provider], maps: [map]}
    Rails.logger.info contents if verbose

    if !map_model || map_model.layer_ids.include?(layer.id)
      file = "tegola/apps/#{provider_name}.toml"
      if soft && File.exist?(file)
        existing_content = File.read file
        if existing_content != TOML::Generator.new(contents).body
          File.write file, TOML::Generator.new(contents).body
          ret.push file
        end
      else
        File.write file, TOML::Generator.new(contents).body
        ret.push file
      end
    end
    children = layer.children_layers.where(workspace:)
    children = children.where id: map_model.layer_ids if map_model
    return ret if children.empty?

    provider_name = provider_name.sub "-features", "-children"
    provider = {
      name: provider_name,
      type: "mvt_postgis",
      uri: "postgres://${POSTGRES_USER}:${POSTGRES_PASSWORD}@${POSTGRES_HOST}:${POSTGRES_PORT}/${POSTGRES_DB}?sslmode=${TEGOLA_POSTGIS_SSL}&pool_max_conns=5",
      srid: 3857,
      layers: []
    }
    map = {name: provider_name, center: [0.0, 0.0, 10.0], layers: []}
    children.includes(
      %i[
        original_layer
        feature_public_displays
        layer_source
      ]
    ).find_each do |sub_layer|
      unless provider[:layers].find { |p| p[:name] == sub_layer.layers }
        provider[:layers].push build_tegola_provider sub_layer
        map[:layers].push build_tegola_layer sub_layer, provider_name
      end
    end

    contents = {providers: [provider], maps: [map]}
    Rails.logger.info contents if verbose
    file = "tegola/apps/#{provider_name}.toml"
    if soft && File.exist?(file)
      existing_content = File.read file
      return ret if existing_content == TOML::Generator.new(contents).body
    end
    File.write file, TOML::Generator.new(contents).body
    ret.push file
    ret
  end

  def self.refresh_tegola_scenario workspace, soft: false
    return if Layer.where(workspace:, is_imported: true, layer_type: LayerType.scenario).empty?

    provider_name = "#{workspace}-scenario-features"
    provider = {
      name: provider_name,
      type: "mvt_postgis",
      uri: "postgres://${POSTGRES_USER}:${POSTGRES_PASSWORD}@${POSTGRES_HOST}:${POSTGRES_PORT}/${POSTGRES_DB}?sslmode=${TEGOLA_POSTGIS_SSL}&pool_max_conns=5",
      srid: 3857,
      layers: []
    }
    maps = []

    Layer.where(workspace:, is_imported: true, layer_type: LayerType.scenario).find_each do |scenario_layer|
      provider[:layers].push build_tegola_provider_scenario scenario_layer
      map_name = "#{scenario_layer.workspace}-#{scenario_layer.sql_table.tr "_", "-"}"
      maps.push(
        {
          name: map_name,
          center: [0.0, 0.0, 10.0],
          layers: [build_tegola_layer(scenario_layer, provider_name)]
        }
      )
    end

    contents = {providers: [provider], maps:}
    file = "tegola/apps/#{workspace}-scenario-features.toml"
    if soft && File.exist?(file)
      existing_content = File.read file
      return if existing_content == TOML::Generator.new(contents).body
    end
    File.write file, TOML::Generator.new(contents).body
    [file]
  end

  def self.refresh_tegola_forecast workspace, soft: false
    organisation = Organisation.find_by(workspace:)
    return if organisation.authorized_forecast_bulletins.empty?

    provider_name = "#{workspace}-forecast-features"
    provider = {
      name: provider_name,
      type: "mvt_postgis",
      uri: "postgres://${POSTGRES_USER}:${POSTGRES_PASSWORD}@${POSTGRES_HOST}:${POSTGRES_PORT}/${POSTGRES_DB}?sslmode=${TEGOLA_POSTGIS_SSL}&pool_max_conns=5",
      srid: 3857,
      layers: []
    }
    maps = []

    organisation.authorized_forecast_bulletins.find_each do |bulletin|
      interval = 0
      if bulletin.layers.is_a? String
        layer = build_tegola_provider_forecast bulletin
        next unless layer

        provider[:layers].push layer
        map_name = "#{workspace}-forecast-#{bulletin.id}-features"
        maps.push(
          {
            name: map_name,
            center: [0.0, 0.0, 10.0],
            layers: [
              {
                provider_layer: "#{provider_name}.forecast-#{bulletin.id}",
                min_zoom: 7,
                max_zoom: 20
              }
            ]
          }
        )
      elsif bulletin.layers.is_a? Hash
        to = bulletin.forecastable_model.time_intervals.last.to
        while interval < to
          layer = build_tegola_provider_forecast bulletin, interval, [to, interval + MAX_INTERVALS_PER_LAYER].min

          Rails.logger.debug "#{interval} #{[to, interval + MAX_INTERVALS_PER_LAYER].min} #{layer}" if bulletin.id == 7
          unless layer
            interval += MAX_INTERVALS_PER_LAYER
            next
          end

          provider[:layers].push layer
          map_name = "#{workspace}-forecast-#{bulletin.id}-#{interval}-features"
          maps.push(
            {
              name: map_name,
              center: [0.0, 0.0, 10.0],
              layers: [
                {
                  provider_layer: "#{provider_name}.forecast-#{bulletin.id}-#{interval}",
                  min_zoom: 7,
                  max_zoom: 20
                }
              ]
            }
          )
          interval += MAX_INTERVALS_PER_LAYER
        end
      end
      Rails.logger.debug "#{provider} #{maps} " if bulletin.id == 7
    end
    contents = {providers: [provider], maps:}

    file = "tegola/apps/#{workspace}-forecast-features.toml"
    if soft && File.exist?(file)
      existing_content = File.read file
      return if existing_content == TOML::Generator.new(contents).body
    end
    File.write file, TOML::Generator.new(contents).body
    [file]
  end

  def self.refresh_all_tegola
    errors = []
    files = []
    Organisation.all.each do |organisation|
      begin
        files << refresh_tegola_workspace(organisation.workspace, soft: true)
      rescue StandardError => error
        errors.push ["workspace", organisation.workspace, error]
      end
      begin
        files << refresh_tegola_forecast(organisation.workspace, soft: true)
      rescue StandardError => error
        errors.push ["forecast", organisation.workspace, error]
      end
    end
    [files.flatten.compact, errors]
  end

  def self.build_tegola_provider layer, impacted_only: false, req_columns: []
    is_child = layer.layer_source.is_child_default
    cols = "ST_AsMVTGeom(ST_Force2D(wkb_geometry::geometry), !BBOX!) AS wkb_geom, ogc_fid"
    layer.feature_public_displays.each do |att|
      col = att.column_name
      col = "CAST(#{col} as #{att.feature_type})" if att.feature_type.present?
      col = "COALESCE(#{col}, #{att.null_value})" if att.null_value.present?
      cols += ", #{col} AS #{att.column_name}"
    end
    columns = layer.features.attribute_names
    cols += ",h_min,h_max" if layer.scenario? && columns.include?("h_min") && columns.include?("h_max")
    cols += ",center" if columns.include? "center"
    cols += ",bounding_box" if columns.include? "bounding_box"
    cols += "," + layer.label_as_sql + " as label" if layer.label_format.present?
    # cols += "," + req_columns.join(",") if req_columns.exclude.length
    sql = if is_child
            %(SELECT #{cols}
              FROM #{layer.original_layer.sql_table_with_schema}
              WHERE wkb_geometry && !BBOX! AND #{layer.parent_filter})
          else
            "SELECT #{cols} FROM #{layer.sql_table_with_schema}  WHERE wkb_geometry && !BBOX!"
          end
    if impacted_only
      sql += " AND ogc_fid IN (SELECT feature_id FROM projections.feature_threats WHERE feature_type='#{layer.feature_class_name}') AND " +
             req_columns.map { |c| "#{c} IS NOT NULL" }
                        .join(" AND ")
    end
    {
      name: layer.layers,
      geometry_fieldname: "wkb_geom",
      geometry_type: layer.geometry_type == "circle" || layer.geometry_type == "symbol" ? "MultiPoint" : "MultiPolygon",
      id_fieldname: "ogc_fid",
      sql:
    }
  end

  def self.build_tegola_provider_scenario layer
    columns = layer.features.attribute_names
    cols = "ST_AsMVTGeom(ST_Force2D(wkb_geometry::geometry), !BBOX!) AS wkb_geom, ogc_fid"
    cols += ",h_min,h_max" if layer.scenario? && columns.include?("h_min") && columns.include?("h_max")
    cols += ",alea" if layer.scenario? && columns.include?("alea")
    cols += ",niv" if layer.scenario? && layer.sql_table.include?("zini")
    if layer.features.attribute_names.include? "simplify"
      if layer.organisation.workspace == "keyroscommercial"
        sql = "SELECT #{cols} FROM #{layer.sql_table_with_schema}  WHERE simplify=CASE WHEN !ZOOM!<=9 THEN 160 WHEN !ZOOM!<=10 THEN 80 WHEN !ZOOM!<=11 THEN 40 WHEN !ZOOM!<=12 THEN 20 WHEN !ZOOM!<=13 THEN 10 WHEN !ZOOM!<=14 THEN 5 WHEN !ZOOM!<=15 THEN 2 ELSE 0 END AND wkb_geometry && !BBOX!"
      else
        sql = "SELECT #{cols} FROM #{layer.sql_table_with_schema}  WHERE simplify=CASE WHEN !ZOOM!<=11 THEN 40 WHEN !ZOOM!<=12 THEN 20 WHEN !ZOOM!<=13 THEN 10 WHEN !ZOOM!<=14 THEN 5 WHEN !ZOOM!<=15 THEN 2 ELSE 0 END AND wkb_geometry && !BBOX!"
      end
    else
      sql = "SELECT #{cols} FROM #{layer.sql_table_with_schema}  WHERE wkb_geometry && !BBOX!"
    end
    {
      name: layer.layers,
      geometry_fieldname: "wkb_geom",
      geometry_type: layer.geometry_type == "circle" || layer.geometry_type == "symbol" ? "MultiPoint" : "MultiPolygon",
      id_fieldname: "ogc_fid",
      sql:
    }
  end

  def self.build_tegola_provider_forecast bulletin, interval_start = 0, interval_end = nil
    return if interval_end - interval_start <= 0

    if bulletin.layers.is_a? String
      sql = "SELECT ST_AsMVTGeom(ST_Force2D(wkb_geometry::geometry), !BBOX!) AS wkb_geom, ogc_fid,level,timestep FROM #{bulletin.organisation.workspace}.#{bulletin.layers} WHERE wkb_geometry && !BBOX!"
      return {
        name: "forecast-#{bulletin.id}",
        geometry_fieldname: "wkb_geom",
        geometry_type: "MultiPolygon",
        id_fieldname: "ogc_fid",
        sql:
      }
    elsif bulletin.layers.is_a? Hash
      sql = bulletin.layers.filter_map do |interval, layer_ids|
        if interval_start.present? && interval_end.present? && (interval.to_i < interval_start || interval.to_i >= interval_end)
          next
        end

        layer_ids = [layer_ids] if layer_ids.is_a? Numeric
        layer_ids.map do |layer_id|
          layer = Layer.find layer_id
          cols = "ST_AsMVTGeom(ST_Force2D(wkb_geometry::geometry), !BBOX!) AS wkb_geom, ogc_fid,h_min,h_max,#{interval} AS timestep"
          "SELECT #{cols} FROM #{layer.sql_table_with_schema}  WHERE simplify=CASE WHEN !ZOOM!<=12 THEN 40 WHEN !ZOOM!<=13 THEN 20 WHEN !ZOOM!<=14 THEN 10 WHEN !ZOOM!<=15 THEN 5 WHEN !ZOOM!<=16 THEN 2 ELSE 0 END AND wkb_geometry && !BBOX!"
        end
      end.flatten.join(" UNION ALL ")
    end
    return if sql.empty?

    {
      name: "forecast-#{bulletin.id}-#{interval_start}",
      geometry_fieldname: "wkb_geom",
      geometry_type: "MultiPolygon",
      id_fieldname: "ogc_fid",
      sql:
    }
  end

  def self.build_tegola_layer layer, workspace, zoom_level: nil
    map_layer = {provider_layer: "#{workspace}.#{layer.layers}", min_zoom: 7, max_zoom: 20}
    if layer.layers == "region"
      map_layer[:min_zoom] = 2
      map_layer[:max_zoom] = 8
    elsif layer.layers == "departement"
      map_layer[:min_zoom] = 5
      map_layer[:max_zoom] = 10
    elsif layer.layers == "epci"
      map_layer[:min_zoom] = 5
      map_layer[:max_zoom] = 14
    elsif layer.layers == "commune"
      map_layer[:min_zoom] = 11
      map_layer[:max_zoom] = 17
    elsif layer.layers.start_with? "zones_inondable"
      map_layer[:min_zoom] = 8
    elsif layer.layers.start_with? "isoh"
      map_layer[:min_zoom] = 8
    elsif layer.organisation.workspace == "keyroscommercial"
      map_layer[:min_zoom] = 5
    end

    if zoom_level
      map_layer[:min_zoom] = zoom_level
    else
      map_layer[:min_zoom] = 14 if [
        LayerType.dynamic,
        LayerType.adress
      ].include?(layer.layer_type) && !layer.zoom_level

      map_layer[:min_zoom] = layer.zoom_level if layer.zoom_level
    end
    map_layer[:dont_simplify] = true if layer.geometry_type == "line"

    map_layer
  end

  def initialize layer
    @layer = layer
  end

  # Returns the EPSG code of the layer's projection
  def epsg
    filename = @layer.export_file! Settings.shapefiles_folder

    fail "File not found" if filename.blank?

    response = RestClient.post "#{BASE_URL}/epsg", file: filename
    result = JSON.parse response.body
    to_epsg result["epsg"]
  end

  # Geoserver only accepts EPSG projections
  def to_epsg proj
    return proj if /^EPSG:\d+$/.match?(proj)

    EPSG_ALTERNATIVES[proj.to_sym] || fail(Layer::EpsgNotFound)
  end

  # Call layer-importer to import shapefile and setup the feature class
  def import!
    layer_importer_params = import_params
    validate_required_attributes!
    Rails.logger.warn "#{BASE_URL}/import"

    RestClient::Request.execute(
      method: :post,
      url: "#{BASE_URL}/import",
      timeout: 24.hours, # Could be very long
      headers: {params: layer_importer_params}
    )
    @layer.setup_feature_class!
    GraphDbService.import_layer! @layer if Settings.v2
  end

  def export format = "geojson"
    filename = @layer.shapefile.filename.to_s
    filename = File.basename(filename, File.extname(filename)) + "." + format

    response = RestClient::Request.execute(
      method: :post,
      url: "#{BASE_URL}/export",
      headers: {
        params: @layer.attributes.symbolize_keys.merge({format:, filename:})
      }
    )

    x = File.new "/tmp/#{filename}", "w+"
    x.binmode
    x << response.body
    x.rewind
    x
  end

  # Layer-importer expects a file with saome mandatory parameters
  def import_params
    Rails.logger.debug "Worker shapefile #{@layer.shapefile}"
    filename = @layer.export_file!
    params = @layer.attributes.symbolize_keys
    params[:file] = filename
    params[:projection] = @layer.projection.to_s
    params.filter { |k, _| IMPORT_PARAMS.include? k }
  end

  private

  # Check if all required attributes are present
  # TODO: check if the layer is already imported
  def validate_required_attributes!
    missing_attributes = REQUIRED_ATTRIBUTES.select { |attr| @layer[attr].blank? }
    return if missing_attributes.blank?

    throw "Missing attributes: #{missing_attributes.join ", "}"
  end
end

# def self.refresh_tegola_static workspace
#   zichs_layer = Layer.where(name: "ZICH", workspace:).first
#   workspace = zichs_layer.schema + "forecasts"

#   map = {name: workspace, center: [0.0, 0.0, 10.0], layers: []}
#   provider = {
#     name: workspace,
#     type: "mvt_postgis",
#     uri: "postgres://${POSTGRES_USER}:${POSTGRES_PASSWORD}@${POSTGRES_HOST}:${POSTGRES_PORT}/${POSTGRES_DB}?sslmode=${TEGOLA_POSTGIS_SSL}",
#     srid: 3857,
#     layers: []
#   }

#   ResultRegistering.all.find_each do |result_registering|
#     result_table = "#{result_registering.forecast_bulletin.id}_#{result_registering.started_at.iso8601(0).delete("-").delete(
#       ":"
#     )}"
#     layer_result_table = "\"#{zichs_layer.schema}\".\"#{result_table}\""
#     cols = "ST_AsMVTGeom(ST_Force2D(wkb_geometry::geometry), !BBOX!) AS wkb_geom, ogc_fid, hauteurmin, interval"
#     prov = {
#       name: result_table,
#       geometry_fieldname: "wkb_geom",
#       geometry_type: "MultiPolygon",
#       id_fieldname: "ogc_fid",
#       sql: "SELECT #{cols} FROM #{layer_result_table}  WHERE wkb_geometry && !BBOX!"
#     }
#     provider[:layers].push prov

#     map_layer = {provider_layer: "#{workspace}.#{result_table}", min_zoom: 7, max_zoom: 20}
#     map[:layers].push map_layer
#   end

#   contents = {providers: [provider], maps: [map]}

#   File.write "tegola/apps/#{workspace}.toml", TOML::Generator.new(contents).body
# end
