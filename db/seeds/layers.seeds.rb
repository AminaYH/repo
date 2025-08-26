# frozen_string_literal: true

LAYER_SOURCES = [
  {name: "TileMVT", fields: %w[attributions projection url], is_import_default: true},
  {name: "Child layer", fields: %w[attributions projection url], is_child_default: true},
  {name: "Derived layer", fields: %w[attributions projection url]},
  {name: "TileWMS", fields: %w[attributions projection url]},
  {name: "OSM", fields: %w[attributions projection url]},
  {name: "TileJSON", fields: %w[attributions projection url]},
  {name: "XYZ", fields: %w[attributions projection url]},
  {
    name: "WMTS",
    fields: %w[
      url
      layer
      matrixSet
      format
      projection
      tileGrid
      crossOrigin
      style
      attributions
    ]
  }
].freeze

EPCI_URL = "https://projections-public.s3.fr-par.scw.cloud/1541900b-96d8-4fd5-8ab2-ba9827b29c2a/EPCI.zip"
IRIS_URL = "https://projections-public.s3.fr-par.scw.cloud/1541900b-96d8-4fd5-8ab2-ba9827b29c2a/IRIS.zip"

IGN_ATTRIBUTIONS = '<a href="https://www.ign.fr/" target="_blank">IGN</a>'

after :geoserver_setup do
  return if Layer.any? # Seed already planted

  LAYER_TYPES.map { |name| LayerType.find_or_create_by! name: }

  LayerType.where(name: "static").update(is_default: true)

  LAYER_SOURCES.each { |source| LayerSource.create! source }

  # Standard background layers
  return if Rails.env.test?

  organisation = Organisation.public_org
  layer_type = LayerType.background

  Layer.create!(
    name: "OSM",
    organisation:,
    is_visible_by_default: false,
    fa_icon: "globe",
    layer_type:,
    geometry_type: "raster",
    layer_source: LayerSource.find_by(name: "XYZ"),
    source_url: "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
    attributions: "&#169; " \
                  '<a href="https://www.openstreetmap.org/copyright" target="_blank">' \
                  "OpenStreetMap</a> " \
                  "contributors."
  )

  Layer.create!(
    name: "Sombre",
    organisation:,
    is_visible_by_default: false,
    fa_icon: "moon",
    layer_type:,
    geometry_type: "raster",
    layer_source: LayerSource.find_by(name: "XYZ"),
    source_url: "https://a.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png",
    attributions: '<a href="https://carto.com/" target="_blank">Carto</a>'
  )

  Layer.create!(
    name: "Ortho",
    organisation:,
    projection: "EPSG:3857",
    fa_icon: "satellite",
    is_visible_by_default: true,
    layer_type:,
    geometry_type: "raster",
    layer_source: LayerSource.find_by(name: "XYZ"),
    source_url: "https://data.geopf.fr/wmts?layer=ORTHOIMAGERY.ORTHOPHOTOS.BDORTHO&style=normal&tilematrixset=PM&Service=WMTS&Request=GetTile&Version=1.0.0&Format=image%2Fjpeg&TileMatrix={z}&TileCol={x}&TileRow={y}",
    attributions: IGN_ATTRIBUTIONS
  )

  vigicrue_layer = Layer.create!(
    name: "Station Vigicrue",
    organisation:,
    projection: "EPSG:3857",
    fa_icon: "chart-line",
    is_visible_by_default: true,
    layer_type: LayerType.provider,
    geometry_type: "symbol",
    layer_source: LayerSource.find_by(name: "TileMVT"),
    workspace: "public",
    schema: "public",
    is_imported: true,
    skip_geoserver_management: true,
    paint: {"icon-color": "cyan"},
    label_format: "%{lbstationh}s", # rubocop:disable Style/FormatStringToken
    attributions: '<a href="https://www.vigicrues.gouv.fr/" target="_blank">Vigicrues</a>'
  )

  sql_path_file = Rails.root.join "db/seeds/data/stations_vigicrue.sql"
  execute_sql_file! sql_path_file
  vigicrue_layer.feature_public_displays.create!(
    public_name: "Code station",
    attribute_name: "cdstationh",
    column_name: "cdstationh",
    searchable: true
  )

  def create_public_layer data_file_path,
                          name,
                          layer_type,
                          label_format,
                          fa_icon,
                          paint,
                          attributions,
                          zoom_level = nil,
                          layer = Layer.new(
                            name:,
                            organisation: Organisation.public_org,
                            projection: "EPSG:2154",
                            fa_icon:,
                            is_visible_by_default: true,
                            layer_type:,
                            geometry_type: "fill",
                            layer_source: LayerSource.find_by(name: "TileMVT"),
                            workspace: "public",
                            schema: "public",
                            is_imported: true,
                            force_sync_jobs: true,
                            skip_geoserver_management: true,
                            paint:,
                            label_format:,
                            zoom_level:,
                            attributions:
                          )
    file_io = File.open data_file_path, "r"
    file_name = File.basename data_file_path
    layer.shapefile.attach io: file_io, filename: file_name
    layer.save
  end

  def dowload_and_create_public_layer url,
                                      name,
                                      layer_type,
                                      label_format,
                                      fa_icon,
                                      paint,
                                      attributions,
                                      zoom_level = nil,
                                      temp_data_folder_path = Rails.root.join("db/seeds/data/tmp")
    unless Dir.exist? temp_data_folder_path
      FileUtils.mkdir_p temp_data_folder_path
      Rails.logger.info "Folder created at #{temp_data_folder_path}"
    end
    temp_data_file_path = Rails.root.join temp_data_folder_path, "#{name}.zip"
    unless File.exist? temp_data_file_path
      Rails.logger.info "Downloading #{name}.zip from #{url}"
      download_public_file_to_local url, temp_data_file_path
    end
    create_public_layer temp_data_file_path, name, layer_type, label_format, fa_icon, paint, attributions, zoom_level
  end

  dowload_and_create_public_layer(
    EPCI_URL,
    "EPCI",
    LayerType.stake,
    "%{nom}s", # rubocop:disable Style/FormatStringToken
    "map-marked-alt",
    {"fill-color": "transparent", "fill-outline-color": "lightgrey"},
    IGN_ATTRIBUTIONS
  )

  dowload_and_create_public_layer(
    IRIS_URL,
    "IRIS",
    LayerType.static,
    "%{nom_com}s-%{nom_iris}s", # rubocop:disable Style/FormatStringToken
    "compass",
    {"fill-color": "transparent", "fill-outline-color": "white"},
    IGN_ATTRIBUTIONS,
    10
  )
end
