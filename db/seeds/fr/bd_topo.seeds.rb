# frozen_string_literal: true

# This file should contain all the record creation needed to seed the database with its default values.
# The data can then be loaded with the rails db:seed command (or created alongside the database with db:setup).
#
# Examples:
#
#   movies = Movie.create([{ name: 'Star Wars' }, { name: 'Lord of the Rings' }])
#   Character.create(name: 'Luke', movie: movies.first)

# Rake::Task['db:reset'].invoke

# -----------------------------
# PostgreSQL schemas
# db:reset drop schema, but don't run migrations to recreate them ...
# -----------------------------
require "faker"
require "oj"

BDTOPO_ROOT = "/bdtopo_data/"
BDTOPO_PROJECTION = "EPSG:2154"
BDTOPO_URL = "https://geoservices.ign.fr/bdtopo"
BDTOPO_LAYERS = JSON.parse File.read("db/seeds/bd_topo/dbtopo.json")
MVT_layer_source = LayerSource.where(name: "TileMVT").first
SCHEMA = "seinemaritime"
ORGANISATION = "Seine-Maritime"
LATITUDE = 49.3602
LONGITUDE = 1.074
USER = "seinemaritime@keyros.org"
ONLY_FROM = false # "AERODROME"
SCHEMAS = ActiveRecord::Base.connection_db_config.configuration_hash[:schema_search_path].split ","
SCHEMAS.append SCHEMA if SCHEMAS.exclude? SCHEMA
PG_STATEMENT_TIMEOUT = 10.minutes * 1000 # Statement timeout in ms
ActiveRecord::Base.connection.execute "SET statement_timeout=#{PG_STATEMENT_TIMEOUT}"

at_exit { ActiveRecord::Base.connection.execute "RESET statement_timeout" }

SCHEMAS.each { |schema| ActiveRecord::Base.connection.execute "CREATE SCHEMA IF NOT EXISTS #{schema};" }

begin
  @tries ||= 0
  GeoserverService.setup!
rescue StandardError => error
  Rails.logger.error "GeoserverService.setup! failed: #{error.message}"
  @tries += 1
  sleep @tries
  retry if @tries < 10
end

module Layers
  STATIONS_H = "Stations de hauteur d'eau"
  RESEAU_ELEC = "Réseau électrique"
end

def random_height
  ((rand(20) / 10.0) + 4).round 2
end

# -----------------------------
# Layers attributes
# -----------------------------

# Les infrastructures dites complexes incluent les 'providers' et les 'statics'
DYNAMIC_LAYER_TYPE = LayerType.find_by name: "dynamic"
STATIC_LAYER_TYPE = LayerType.find_by name: "static"
provider_layer_type = LayerType.find_by name: "provider"

LAYER_CONFIGS = [
  {
    name: Layers::STATIONS_H,
    filename: "stations zones.geojson",
    geometry_type: "line",
    source_url: "",
    layer_type: provider_layer_type,
    variables: [{name: "hauteur_eau", type: "number"}],
    public_attributes: [
      {column: "station_re", name: "Nom", is_identifier: true}
    ],
    fa_icon: "ruler-vertical",
    is_visible_by_default: false,
    style: {
      rules_attributes: [
        {
          name: "WaterStations",
          style: {
            stroke: "#000000",
            "stroke-width": 1
          },
          filters: []
        }
      ]
    }
  }
].freeze

def self.create_organisation
  return Organisation.find_by name: ORGANISATION if Organisation.find_by(name: ORGANISATION).present?

  Organisation.create! name: ORGANISATION
end

def self.create_basic_user organisation
  return if User.find_by(email: USER, organisation:).present?

  demo_user = User.create! username: USER, password: "Keyros1", email: USER, organisation:, confirmed_at: Time.zone.now
  demo_user.add_role "user"
  demo_user.add_role :admin
end

def self.add_missing_columns demo_layer
  original_data_path = Rails.root.join BDTOPO_ROOT, demo_layer[:filename]
  demo_layer[:data_path] = "/tmp/#{demo_layer[:filename]}"

  # --------------------
  # Add missing columns
  # --------------------
  data = Oj.load File.read(original_data_path)
  demo_layer[:completed_data] = data

  new_columns = []
  if demo_layer[:dependencies].present?
    demo_layer[:dependencies].each do |dependency|
      new_columns << {name: dependency[:column], default_value: dependency[:default_value]}
      dependency[:requirements].each do |requirement|
        next unless requirement[:column]

        new_columns << {name: requirement[:column], default_value: -> { 0.0 }}
      end
    end
  end

  if demo_layer[:added_public_attributes].present?
    demo_layer[:added_public_attributes].each do |attribute|
      if attribute[:possible_values].present?
        new_columns << {
          name: attribute[:column],
          default_value: attribute[:possible_values][rand(0..attribute[:possible_values].size - 1)]
        }
      elsif attribute[:generator].present?
        new_columns << {
          name: attribute[:column],
          default_value: if attribute[:generator_arguments].present?
                           attribute[:generator].call(**attribute[:generator_arguments])
                         else
                           attribute[:generator].call
                         end
        }
      end
    end
  end

  return if new_columns.none?

  data["features"].each do |feature|
    new_columns.each do |new_column|
      feature["properties"][new_column[:name]] = new_column[:default_value].try(:call) || new_column[:default_value]
    end

    demo_layer[:completed_data] = data
  end
end

def self.determine_kept_features demo_layer
  return demo_layer[:completed_data]["features"] unless demo_layer[:reduction]

  res = demo_layer[:completed_data]["features"]

  if demo_layer[:reduction][:boundings]
    res &= keep_features_in_boundings(demo_layer, demo_layer[:completed_data]["features"])
  end

  res &= keep_random_features(demo_layer, demo_layer[:completed_data]["features"]) if demo_layer[:reduction][:one_of]

  res
end

def self.keep_features_in_boundings demo_layer, features
  kept_features = []

  features.each do |f|
    next if f["geometry"]["coordinates"][0].nil?

    next if f["geometry"]["coordinates"][0][0][0] <= demo_layer[:reduction][:boundings][:min_x] ||
            f["geometry"]["coordinates"][0][0][0] >= demo_layer[:reduction][:boundings][:max_x] ||
            f["geometry"]["coordinates"][0][0][1] <= demo_layer[:reduction][:boundings][:min_y] ||
            f["geometry"]["coordinates"][0][0][1] >= demo_layer[:reduction][:boundings][:max_y]

    kept_features += [f]
  end
  kept_features
end

def self.keep_random_features demo_layer, features
  kept_features = []

  one_of = demo_layer[:reduction][:one_of]

  features.each_with_index do |f, counter|
    next if (counter.modulo one_of).nonzero?

    kept_features += [f]
  end

  kept_features
end

def self.save_file_with_curated_data demo_layer, organisation
  demo_layer[:data_path] = "/tmp/#{demo_layer[:filename]}"

  # ----------------------------
  # Create new geoJSON file
  # ----------------------------
  data_path = Rails.root.join BDTOPO_ROOT, demo_layer[:data_path]

  demo_layer[:completed_data]["features"] = determine_kept_features demo_layer

  File.write data_path, Oj.dump(demo_layer[:completed_data])
  file_io = File.open data_path, "r"

  Layer.find_by(name: demo_layer[:name]).try(:destroy)

  layer = Layer.new(
    name: demo_layer[:name],
    organisation:,
    layer_type: demo_layer[:layer_type],
    geometry_type: demo_layer[:geometry_type],
    layer_source: MVT_layer_source,
    is_imported: true,
    projection: demo_layer[:projection] || Layer::DEFAULT_GEOJSON_PROJECTION,
    source_url: demo_layer[:url],
    fa_icon: demo_layer[:fa_icon],
    is_visible_by_default: false,
    force_sync_jobs: true,
    paint: demo_layer[:paint],
    skip_geoserver_management: true,
    workspace: SCHEMA,
    schema: SCHEMA
  )
  layer.shapefile.attach io: file_io, filename: File.basename(data_path)
  layer.save!

  # --------------------------------
  # Wait for layers to be imported
  # --------------------------------
  wait_statuses = %I[pending working]
  Timeout.timeout 60 * 5 do # Wait 5 minutes for layer data to be imported
    sleep 1 until wait_statuses.all? { |state| Resque.info[state].zero? }
  end

  sleep 2 # Wait for layer to be imported, including its icon
  demo_layer[:instance] = layer.reload

  return if demo_layer[:style].blank?

  demo_layer[:style][:layer] = demo_layer[:instance]
  style = LayerStyle.find_or_initialize_by layer: demo_layer[:instance]
  style.skip_geoserver_management = true
  style.update! demo_layer[:style]
end

def import_bd_topo_files organisation
  passed = true
  passed = false if ONLY_FROM
  Dir.glob "#{BDTOPO_ROOT}/**/*.shp" do |data_path|
    Rails.logger.info "working on: #{data_path}..."
    filename = File.basename data_path
    name = File.basename filename, ".shp"

    passed = true if name == ONLY_FROM
    next unless passed

    next if BDTOPO_LAYERS[name].nil?

    fa_icon = BDTOPO_LAYERS[name]["icon"]
    literal_name = BDTOPO_LAYERS[name]["name"]
    geometry_type = BDTOPO_LAYERS[name]["geometry_type"]
    paint = BDTOPO_LAYERS[name]["paint"]

    next if geometry_type.nil?

    # next if name == "BATIMENT" # Temporarily skip batiment, it is huge

    zfpath = Rails.root.join "/tmp", "#{name}.zip"

    File.basename File.dirname data_path
    # layer_type = STATIC_LAYER_TYPE
    layer_type = DYNAMIC_LAYER_TYPE # if %w[BATI SERVICES_ET_ACTIVITES].include? type
    Zip::File.open zfpath, Zip::File::CREATE do |zipfile|
      Dir.glob "#{File.dirname data_path}/#{name}.*" do |tozip|
        zipfile.add File.basename(tozip), tozip
      rescue Zip::EntryExistsError
        Rails.logger.debug "Attempt to double add #{tozip}"
      end
    end

    file_io = File.open zfpath, "r"

    # Layer.find_by(name:).try(:destroy)

    layer = Layer.new(
      name: literal_name,
      organisation:,
      layer_type:,
      layer_source: MVT_layer_source,
      geometry_type:,
      is_imported: true,
      projection: BDTOPO_PROJECTION,
      source_url: BDTOPO_URL,
      fa_icon:,
      is_visible_by_default: true,
      force_sync_jobs: true,
      schema: SCHEMA,
      workspace: SCHEMA,
      skip_geoserver_management: true,
      paint:
    )
    layer.shapefile.attach io: file_io, filename: "#{name}.zip"
    layer.save!

    # --------------------------------
    # Wait for layers to be imported
    # --------------------------------
    wait_statuses = %I[pending working]
    Timeout.timeout 60 * 20 do # Wait 5 minutes for layer data to be imported
      sleep 1 until wait_statuses.all? { |state| Resque.info[state].zero? }
    end
    layer.name = literal_name
    layer.save
    sleep 2 # Wait for layer to be imported, including its icon

    file_io.close
    File.delete zfpath
  end
end

# -------------------------------
# Unique feature by map point
# -------------------------------
def self.delete_all_duplicate_features
  Layer.imported.all.find_each do |layer|
    Layer.connection.execute(
      "
    DELETE FROM #{layer.feature_class.table_name} a USING (
      SELECT MIN(ogc_fid) as ogc_fid, wkb_geometry
        FROM #{layer.feature_class.table_name}
        GROUP BY wkb_geometry HAVING COUNT(*) > 1
      ) b
      WHERE a.wkb_geometry = b.wkb_geometry
      AND a.ogc_fid <> b.ogc_fid
  "
    )
  end
end

# Get model instances
# LAYER_CONFIGS.each do |demo_layer|
#   layer = Layer.where(name: demo_layer[:name]).first
#   demo_layer[:instance] = layer
#   layer.save!
# end

# --------------------------------
# Create feature variables
# --------------------------------
def self.create_all_feature_variables
  Layer.where workspace: SCHEMA do |demo_layer|
    demo_layer[:instance].feature_variables = demo_layer[:variables].map do |variable|
      FeatureVariable.new name: variable[:name], variable_type: variable[:type]
    end
  end
end

# --------------------------------
# Set feature public attributes
# --------------------------------
def self.create_all_feature_public_attributes
  LAYER_CONFIGS.each do |demo_layer|
    (demo_layer[:public_attributes].concat demo_layer[:added_public_attributes].to_a).each_with_index do |attr, index|
      FeaturePublicDisplay.create!(
        layer: demo_layer[:instance],
        public_name: attr[:name],
        attribute_name: attr[:column],
        column_name: attr[:column],
        include_path: [],
        position: index + 1
      )
    end
  end
end

def self.create_forecastable_model organisation
  ForecastableModel::Layer.where(name: "Crue").destroy_all
  ForecastableModel::Layer.create!(
    name: "Crue",
    forecasted_type: Layer.find_by(name: Layers::STATIONS_H).feature_class.name,
    type: ForecastableModel::Layer,
    time_intervals: (0..71).map { |i| {from: i, to: i + 1} },
    attribute_name: "station_re",
    organisation:
  )
end

def self.link_all_features_to_stations
  LAYER_CONFIGS.each_with_index do |layer, _index|
    next if layer[:dependencies].blank?

    layer[:dependencies].each_with_index do |dependency, _index|
      dependent = layer[:instance]
      dependency_layer = Layer.where(name: dependency[:layer]).first

      dependent_table_name = dependent.feature_class.table_name
      dependency_table_name = dependency_layer.feature_class.table_name

      # Set foreign_key to the nearest feature of dependency type
      Layer.connection.execute(
        "
    UPDATE #{dependent_table_name} AS a SET #{dependency[:column]} = (
      SELECT #{dependency[:foreign_column]} FROM #{dependency_table_name} AS b
      WHERE ST_Contains(
        b.wkb_geometry::geometry,
        a.wkb_geometry::geometry
      ) LIMIT 1
    );
  "
      )

      # les features sans stations seront fonctionnelles
      dependent.feature_class.connection.execute "SET statement_timeout=#{PG_STATEMENT_TIMEOUT}"
      dependent.feature_class.where(id_station_hydro: nil).update_all(id_station_hydro: 1, hauteur_max: 9999)
    end
  end
end

# ---------------------------------
# Link dependencies
# ---------------------------------
def self.link_all_dependencies forecastable_model
  LAYER_CONFIGS.each_with_index do |layer, _index|
    next if layer[:dependencies].blank?

    layer[:dependencies].each_with_index do |dependency, _index|
      dependent = layer[:instance]
      dependency_layer = Layer.where(name: dependency[:layer]).first
      # Add station ID as a feature public display for comprehension
      FeaturePublicDisplay.create!(
        public_name: dependency[:column],
        layer: dependent,
        attribute_name: dependency[:column],
        column_name: dependency[:column],
        include_path: [],
        position: 100 # as the station id is not important, put it to the end
      )

      # Set the dependency config up
      dependency_config = FeatureDependencyConfig.create!(
        layer_id: dependent.id,
        dependency_id: dependency_layer.id,
        feature_attribute: dependency[:column],
        dependency_attribute: dependency[:foreign_column]
      )

      dependency[:requirements].each do |requirement|
        next unless requirement[:column]

        Requirement.create!(
          feature_dependency_config: dependency_config,
          feature_attribute: requirement[:column],
          feature_result: "is_functional",
          comparator: requirement[:comparator],
          dependency: forecastable_model,
          dependency_variable: FeatureVariable.where(
            layer_id: dependency_layer.id,
            name: requirement[:compared_column]
          ).first
        )
      end
    end
  end
end

# ---------------------------------
# Create forecast water height values according to real life stations data gathered from enedis by Servane and Yoni
# ---------------------------------
def self.random_height_by_station station
  file = File.read Rails.root.join BDTOPO_ROOT, "stations hauteurs.json"
  stations_heights = JSON.parse file
  meta_columns = %w[name regional_direction scenario_type]
  found = nil
  stations_heights.each do |station_heights|
    station_heights.each do |key, value|
      if (key == "name") && (value == station)
        found = station_heights
        break
      end
    end
  end

  unless found
    Rails.logger.debug station + " NOT FOUND "
    return
  end
  found.each do |risk, height|
    next if meta_columns.include? risk

    return height
  end
end

# ---------------------------------
# Create max water heights values according to real life stations water heights gathered from enedis by Servane and Yoni
# ---------------------------------
def self.set_all_max_height
  high_scenario = ForecastBulletin.last

  value_distribution = {"0": 0.01, "24": 0.02, "48": 0.03}
  values = ForecastValue.select(
    "feature_id,
    MAX(CASE WHEN time_interval = 0 THEN value END) AS t0,
    MAX(CASE WHEN time_interval = 24 THEN value END) AS t24,
    MAX(CASE WHEN time_interval = 48 THEN value END) AS t48"
  )
                        .where(forecast_bulletin_id: high_scenario.id)
                        .group(:feature_id)
                        .order(:feature_id)

  Layer.imported.each do |l|
    next unless l.feature_class.table_exists? && l.feature_class.column_names.include?("hauteur_max")

    total_features = l.feature_class.count

    # Safe features, will stay functional
    l.class.connection.execute(
      %(
      UPDATE #{l.feature_class.table_name} f
      SET hauteur_max = 15 + round(CAST(random()*1 AS numeric), 2)
    )
    )

    value_distribution.each do |time_interval, proportion|
      from_time_interval = "t#{time_interval.to_s.to_i - 24}"
      to_time_interval = "t#{time_interval}"

      Rails.logger.debug "Setting max height for #{proportion * 100}% (#{(total_features * proportion).round}) of the #{total_features} features in #{time_interval}h to make them dysunctional"
      l.class.connection.execute(
        %(
        UPDATE #{l.feature_class.table_name} f
        SET hauteur_max =
        CASE
          #{values.map do |v|
              min = v[from_time_interval] || (v[to_time_interval] - 0.1)
              max = v[to_time_interval]
              "WHEN f.id_station_hydro = #{v.feature_id} THEN round(#{min} + CAST(random()*(#{max}-#{min}) AS numeric), 2)"
            end.join("\n")}
        END
        WHERE ogc_fid IN (SELECT ogc_fid FROM #{l.feature_class.table_name} ORDER BY random() LIMIT #{(total_features * proportion).round})
        RETURNING ogc_fid
      )
      )
    end
  end
end

# ----------------------------------------
# Delete unused gauging stations
# ----------------------------------------

# in_use_gauging_station_ids = Layer.where(name: 'Postes électriques').first
#                                   .feature_class.select(:id_station_hydro).all.distinct
#                                   .map(&:id_station_hydro)
# station_feature = Layer.where(name: 'Stations Hydrométriques').first.feature_class

# station_feature.connection.execute("
#   DELETE FROM #{station_feature.table_name}
#   WHERE ogc_fid NOT IN (#{in_use_gauging_station_ids.join(',')})")

# ----------------------------------------
# Create flood forecast type
# ----------------------------------------
def self.create_evaluators forecastable_model
  flood_variable = FeatureVariable.where(name: "hauteur_eau").first
  LayerFeatureEvaluator::FloodZich.create!(
    config: {zich_table: "zich_features"},
    feature_variable: flood_variable,
    forecastable_model:
  )
  ["Scénario optimiste", "Scénario moyen", "Scénario pessimiste"].each do |name|
    attr = {name:, forecastable_model:}
    ForecastAlternative.create! attr
  end
end

# ---------------------------------------
# Create a forecast bulletin
# ---------------------------------------
def self.create_forecast_bulletins organisation
  forecastable_model = ForecastableModel.find_by(organisation:)
  forecast_alternatives = forecastable_model.forecast_alternatives
  station_feature = Layer.where(name: Layers::STATIONS_H).first.feature_class

  stations = station_feature.all
  # p stations
  forecast_values = []
  seed = 0.12
  forecast_alternatives.each_with_index do |forecast_alternative, _index|
    if forecast_values.empty?
      # First alternative is optimist
      forecast_values = stations.map do |station|
        value = random_height_by_station station.station_re
        # p station.station_re, value
        next if value.nil?

        value *= 1.5

        forecastable_model.time_intervals.sort_by(&:from)
                          .map do |interval| # rubocopp:disable Layout/SpaceInsideBlockBraces
          value += (0.02 / rand(2..10)) - (interval.from == 1 ? seed : 0.0) # Slow growing values
          {
            time_interval: interval.from,
            feature_type: station_feature.to_s,
            feature_id: station.id,
            value: value.round(2)
          }
        end
      end.flatten.compact
    else
      # Other alternatives are more and more pessimist
      i = 0
      dev = 0.01
      station = ""
      forecast_values = forecast_values.map do |forecast_value|
        if station == forecast_value[:feature_id]
          forecast_value[:value] = (forecast_value[:value] + seed + (i * dev)).round 2
          i += 1
        else
          i = 0
          station = forecast_value[:feature_id]
        end
        forecast_value
      end
    end
    # p forecast_values
    clear_existing_bulletin forecast_alternative
    ForecastBulletin.create!(
      {
        forecast_alternative:,
        name: "Prévisions ##{ForecastBulletin.count + 1}",
        issued_at: Time.zone.now.beginning_of_hour,
        forecast_values_attributes: forecast_values
      }
    )
  end
end

def self.clear_existing_bulletin forecast_alternative
  return if forecast_alternative.forecast_bulletins.none?

  forecast_alternative.forecast_bulletins.first.forecast_values.clear
  forecast_alternative.forecast_bulletins.first.feature_results.clear
  forecast_alternative.forecast_bulletins.first.result_registerings.each { |r| r.logs.clear }
  forecast_alternative.forecast_bulletins.first.result_registerings.clear
  forecast_alternative.forecast_bulletins.first.events.clear
  forecast_alternative.forecast_bulletins.clear
end

# Format number to string matching postgres' format (0 - 1 - 1.5 - 2)
# @param number [float] the original number
# @return [string] the formatted number
def self.format_number number
  number = number.to_s
  number.sub! ".0", "" if number.end_with? ".0"
  number
end

# rubocop:disable Metrics/MethodLength
#
# Create the layer from the given layer_data
# @param layer_data [Hash] the layer data
# @return [Layer] the created layer
def self.generate_zich_style
  zich_levels = [0, 0.5, 1, 1.5, 2, "inf. "].freeze
  require "color"
  zich_gradients = Gradient::Gradient.new(
    0,
    zich_levels.count - 1,
    [Color::RGB.new(135, 206, 250), Color::RGB.new(0, 0, 205)]
  )

  rules = []

  zich_levels.each_with_index do |level, index|
    break if index + 2 >= zich_levels.count

    rules << {
      name: level.to_s,
      filters: [
        {
          style: {
            fill: zich_gradients.get_color(index).html
          },
          sql: "CONCAT(hauteurmin / 1000, 'm - ', (hauteurmin + 500) / 1000, 'm')",
          propertyName: "hauteur_eau",
          propertyValue: "#{format_number level}m - #{format_number zich_levels[index + 1]}m"
        }
      ]
    }
  end

  rules << {
    name: zich_levels[zich_levels.count - 2].to_s,
    filters: [
      {
        style: {
          fill: zich_gradients.get_color(zich_levels.count - 2).html
        },
        sql: "CONCAT('>', hauteurmin / 1000, 'm')",
        propertyName: "hauteur_eau_last_class",
        propertyValue: ">2m"
      }
    ]
  }

  rules
end

def self.import_zichs organisation
  layer_source = LayerSource.where(name: "TileWMS").first

  layer_data = {
    name: "ZICH",
    filename: "WetZone.zip",
    source_url: "https://www.enedis.fr",
    layer_type: STATIC_LAYER_TYPE,
    projection: "EPSG:2154",
    variables: [{name: "hauteur_eau", type: "varchar"}],
    is_visible_by_default: false,
    layer_style: {
      rules_attributes: generate_zich_style
    },
    index: [
      {column: "niveaurisq", name: "niveaurisq", uniq: false},
      {column: "zone", name: "zone", uniq: false}
    ]
  }
  original_data_path = Rails.root.join BDTOPO_ROOT, layer_data[:filename]

  file_io = File.open original_data_path, "r"
  Layer.where(name: layer_data[:name]).find_each(&:destroy)

  statement_timeout = ActiveRecord::Base.connection.query_value "SHOW statement_timeout"
  ActiveRecord::Base.connection.execute "SET statement_timeout=#{10.minutes * 1000}"

  layer = Layer.new(
    name: layer_data[:name],
    organisation:,
    layer_type: layer_data[:layer_type],
    geometry_type: "fill",
    layer_source:,
    is_imported: true,
    format: "image/png",
    projection: layer_data[:projection],
    source_url: layer_data[:url],
    fa_icon: "water",
    is_visible_by_default: layer_data[:is_visible_by_default].nil? ? true : layer_data[:is_visible_by_default],
    force_sync_jobs: true,
    skip_geoserver_management: true,
    schema: SCHEMA,
    workspace: SCHEMA,
    paint: {
      "fill-color": [
        "match",
        %w[
          get
          hauteurmin
        ],
        0,
        "#ddf",
        500,
        "#aaf",
        1000,
        "#88f",
        1500,
        "#44f",
        2000,
        "#00f",
        "transparent"
      ]
    }
  )
  layer.shapefile.attach io: file_io, filename: File.basename(original_data_path)
  layer.save!

  ActiveRecord::Base.connection.execute "SET statement_timeout='#{statement_timeout}'"

  old_style = LayerStyle.where(layer:).first
  old_style.destroy if old_style

  LayerStyle.create! layer_data[:layer_style].merge(
    layer:,
    prevent_cache_update: false,
    skip_geoserver_management: true
  )
  create_index! layer_data
  zich_class = layer.feature_class
  add_column_to_zich_table! zich_class
  set_zich_station_names! zich_class
  zich_class.cleanup_geometry!
  set_zich_station_height! zich_class
end

def self.set_zich_station_height! zich_class
  file = File.read "db/demo_data/stations hauteurs.json"
  stations_heights = JSON.parse file

  meta_columns = %w[name regional_direction scenario_type]
  stations_heights.each do |station_heights|
    i = 1
    station_heights.each do |risk, height|
      next if meta_columns.include? risk

      risk_str = if station_heights["scenario_type"] == "scenario"
                   "R" + risk.sub(".", "")
                 elsif station_heights["scenario_type"] == "risk"
                   "Scn_DAD_" + risk
                 else
                   "Scn_DAD_0" + i.to_s
                 end
      zich_class.where(
        gauging_station_name: station_heights["name"],
        niveaurisq: risk_str
      ).update_all(hauteur_eau_station: height)
      i += 1
    end
  end
end

# Create the index from the given layer_configs
# @param layer_configs [Hash] the layer data
def self.create_index! layer_data
  return unless layer_data[:index]

  layer = Layer.where(name: layer_data[:name]).first
  layer_data[:index].each do |table_index|
    layer.feature_class.connection.execute("CREATE #{table_index[:uniq] ? "UNIQUE" : ""} INDEX IF NOT EXISTS #{layer.layers}_#{table_index[:name]} ON #{layer.feature_class.table_name}(#{table_index[:column]})")
  end
rescue PG::DuplicateTable
  # Index already exists
end

# Fixes the encoding characters errors
# @see https://www.i18nqa.com/debug/utf8-debug.html
def self.fix_charset!
  Layer.find_by(name: Enedis::Layers::POSTES_HTA_BT).update_all("nomposte = REPLACE(REPLACE(nomposte,'Ã?','ô'), 'Ã©', 'é')")
end

# Create the column and index of gauging_station_name
# into the `zichs_feature` table
def self.add_column_to_zich_table! zich_class
  column_name = "gauging_station_name"
  if zich_class.column_names.exclude? column_name
    zich_class.connection.add_column zich_class.table_name, column_name, :string
  end
  index_name = "#{zich_class.index_prefix}_#{column_name}"
  if zich_class.connection.indexes(zich_class.table_name).map(&:name).exclude?(index_name)
    zich_class.connection.add_index zich_class.table_name, column_name, name: index_name
  end

  if zich_class.connection.indexes(zich_class.table_name).map(&:name).exclude?("idx_niveaurisq_gs_name")
    zich_class.connection.add_index(
      zich_class.table_name,
      [:niveaurisq, column_name],
      name: "idx_niveaurisq_gs_name"
    )
  end

  column_name = "hauteur_eau_station"
  if zich_class.column_names.exclude? column_name
    zich_class.connection.add_column zich_class.table_name, column_name, :float
  end
  index_name = "#{zich_class.index_prefix}_#{column_name}"
  return if zich_class.connection.indexes(zich_class.table_name).map(&:name).include?(index_name)

  zich_class.connection.add_index zich_class.table_name, [column_name, :gauging_station_name], name: index_name
end

# Fill the `ziches_features.gauging_station_name` column
def self.set_zich_station_names! zich_class
  file = File.open Rails.root.join(BDTOPO_ROOT, "zich_station_names.csv").to_s, "r"
  CSV.foreach file, col_sep: ";", headers: true do |row|
    name = row[0]
    zones = row[1]
    zich_class.where(zone: zones).update_all(gauging_station_name: name)
  end

  zich_class.where(gauging_station_name: nil).distinct.select(:zone).each do |zich|
    Rails.logger.warn "No station name found for zone #{zich.zone} delete"
    zich_class.where(zone: zich.zone).delete_all
  end
end

def self.upload_icons
  # Copy pre-generated icons to geoserver's shared icon folder
  icons = Dir[Rails.root.join("db/seeds/demo_v2/icons/*").to_s]
  dest_folder = File.join GeoserverService::STYLES_DIRECTORY, "icons"
  icons.each { |filename| FileUtils.cp filename, dest_folder }
end

def self.create_map organisation
  map = Map.create(name: ORGANISATION, longitude: LONGITUDE, latitude: LATITUDE, default_zoom: 11, organisation:)
  map.layers = Organisation.public_org.layers.all + organisation.layers.where(layer_type: LayerType.dynamic)
  map.save
end

def seed_all!
  organisation = create_organisation
  Rails.logger.debug organisation
  create_basic_user organisation

  forecasted_layer = LAYER_CONFIGS.find { |layer| layer[:name] == Layers::STATIONS_H }
  add_missing_columns forecasted_layer
  save_file_with_curated_data forecasted_layer, organisation
  forecastable_model = create_forecastable_model organisation

  import_bd_topo_files organisation
  delete_all_duplicate_features
  create_all_feature_variables

  LayerManager.refresh_tegola organisation.workspace

  upload_icons
  import_zichs organisation

  create_evaluators forecastable_model
  create_forecast_bulletins organisation

  create_map organisation
  # # Layer.imported.map(&:save!)
  ForecastBulletin.all.find_each(&:save)

  # Restart web server to regenerate correct feature classes
  # system "touch #{Rails.root.join "tmp", "restart.txt".to_s}"
end

seed_all!
