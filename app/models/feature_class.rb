# frozen_string_literal: true

##
# Represents a given feature type table. This model is generated dynamically from an imported +Layer+.
# A feature class model "Road" must have been created by `Layer#feature_class` before we can use it directly.
# A safe way to get the model is to always use `Layer#feature_class`
#
#   my_layer = Layer.where(name: 'Roads').first # => #<Layer id: 1, name: 'Roads', ...>
#   my_model = my_layer.feature_class           # => Road
#   a_feature = my_model.last                   # => #<Road ogc_fid: 165, ...>
#
class FeatureClass < ApplicationRecord
  GEOM_ATTR = %w[wkb_geometry geom].freeze
  DT_ATTR = %w[created_at updated_at].freeze
  belongs_to :layer
  attr_writer :layer

  has_many :forecast_values, as: :feature, inverse_of: :feature, primary_key: :ogc_fid, dependent: :destroy
  # Feature results that evaluates this feature's state at a given time
  has_many :feature_results, as: :feature, inverse_of: :feature, primary_key: :ogc_fid, dependent: :destroy
  has_many :threats, class_name: "FeatureThreat", inverse_of: :feature, dependent: :destroy
  has_many :configurations, class_name: "FeatureConfiguration", inverse_of: :feature, dependent: :destroy

  delegate :feature_public_displays, to: :layer
  delegate :feature_dependency_configs, to: :layer
  delegate :feature_identifier_attribute, to: :layer
  delegate :action_plans, to: :configuration
  delegate :conversations, to: :configuration
  delegate :organisation, to: :layer

  has_one :shelter, dependent: :destroy, as: :location

  scope :with_threats,
        lambda { |params|
          joins(:threats).joins(
            %(LEFT OUTER JOIN feature_configurations
            ON feature_configurations.feature_id = #{table_name}.ogc_fid
            AND feature_configurations.feature_type='#{name}')
          )
                         .select(%(#{table_name}.*,
                                  feature_threats.*,
                                  feature_configurations.criticality
                                  #{params[:geo] ? ",ST_AsGeoJson(ST_transform(#{table_name}.wkb_geometry,4326)) AS wgs_geometry" : ""}
                                ))
                         .where(%(feature_threats.scenario_id IN (#{params[:scenario_ids]})
                                  AND feature_threats.feature_type='#{name}'))
        }

  scope :with_results,
        lambda { |bulletin|
          joins([:feature_results])
            .left_outer_joins(:configurations)
            .select("#{table_name}.*, feature_results.*, feature_configurations.criticality")
            .where(%(feature_results.estimated_by_id=#{bulletin.id}
                      AND feature_results.estimated_by_type='#{bulletin.class.name}'
                      AND feature_results.result_registering_id=#{bulletin.last_completed_evaluation.id}
                      AND feature_results.feature_type='#{name}'
                      AND feature_configurations.feature_type='#{name}'))
        }

  scope :with_temporary_results,
        lambda { |bulletin|
          joins([:feature_results])
            .left_outer_joins(:configurations)
            .select("#{table_name}.*, feature_results.*, feature_configurations.criticality")
            .where(%(feature_results.estimated_by_id=#{bulletin.id}
                  AND feature_results.estimated_by_type='#{bulletin.class.name}'
                  AND feature_results.result_registering_id=#{bulletin.last_evaluation.id}
                  AND feature_results.feature_type='#{name}'
                  AND feature_configurations.feature_type='#{name}'))
        }

  alias public_displays feature_public_displays
  alias results feature_results
  self.primary_key = "ogc_fid"
  attr_accessor :dysfunctions_in, :dynamic_properties, :public_values

  def self.organisation
    layer.organisation
  end

  def self.geometry_types
    connection.exec_query("SELECT DISTINCT GeometryType(#{geom_attribute}) AS geom_type FROM #{table_name} LIMIT 1;")
              .rows.flatten
  end

  # Loads all feature classes
  # @description This method is used to load all feature classes models. Since they are dynamically generated, we need to
  #  load them all before using them.
  # @return [Array<Class>]
  # @example
  # FeatureClass.load_all # => [Road, ...]
  def self.load_all
    Layer.imported.includes([:original_layer]).all.map(&:feature_class)
  end

  # Returns the layer associated to the feature class
  # @return [Layer]
  # @example
  # my_layer = Layer.where(name: 'Roads').first # => #<Layer id: 1, name: 'Roads', ...>
  # my_model = my_layer.feature_class           # => Road
  # a_feature = my_model.last                   # => #<Road ogc_fid: 165, ...>
  # my_model.layer                             # => #<Layer id: 1, name: 'Roads', ...>
  def self.layer
    @layer = Layer.where(feature_class_name: name).first
    @layer
  end

  # Returns the column names that have unique values
  # @return [Array<String>]
  # @example
  # Road.columns_having_uniq_values # => ["ogc_fid", "name", "geom"]
  def self.columns_having_uniq_values
    uniq_columns = []
    Rails.cache.fetch "uniq_columns_#{table_name}", expires_in: 1.hour do
      total_count = count
      column_names.each do |col|
        next if %w[ogc_fid wkb_geometry].include? col

        uniq_columns << col if distinct(col).pluck(col).count == total_count
      end
      uniq_columns.sort.uniq.compact
    end
  end

  # Alias for `attribute_names_without_geom`
  # TODO: use `feature_attributes`, since it setup public attributes
  def self.attribute_details
    columns.map { |col| {attribute_name: col.name, attribute_type: col.type} }
           .sort_by { |col| col[:attribute_name] }
  end

  # Gets the public attributes
  # @return [Array<String>]
  def self.public_attributes
    new.attribute_names_without_geom
  end

  # Gets the public attributes
  # @return [Array<String>]
  def self.public_displays
    new.attribute_names_without_geom
  end

  # Gets the public attributes with their type
  # @return [Hash<String, String>]
  # @example
  # Road.attribute_js_types # => {"ogc_fid"=>"ds", "name"=>"ds", "type"=>"ds", "created_at"=>"ds", "updated_at"=>"ds"}
  def self.attribute_and_variables_with_type
    attribute_js_types(public_attributes).merge(variables_with_type)
  end

  # Gets the public attributes with their type
  def self.variables_with_type
    list = {}
    layer.feature_variables.each { |v| list[v.name] = "ds" }
    list
  end

  # Generate a feature name based on its `table_name`
  def self.feature_name
    table_name.delete('"').split(".").last.gsub("_features", "").singularize
  end

  def self.index_prefix
    "idx_" + feature_name
  end

  def self.index_prefix_with_schema
    table_name.gsub(".").first + "." + index_prefix
  end

  # Avoid invalid column names, like reserved Rails words (`type`, etc...)
  def self.fix_column_names!
    rename_type_column!
  end

  # Detects geometry attributes
  def self.geom_attribute
    column_names.find { |k| GEOM_ATTR.include? k }
  end

  # Calculates the layer extent.
  def self.st_extent
    select("st_extent(#{geom_attribute}) as extent").take.extent
  end

  # Calculates the bouding box of the layer.
  def self.calculate_bbox
    bbox = RGeo::Cartesian::BoundingBox.new RGeo::Cartesian.factory
    min = RGeo::Cartesian.factory.point 0, 0
    max = RGeo::Cartesian.factory.point 0, 0
    Rails.logger.warn "Extent could not be calculated" unless st_extent
    if st_extent
      minx, miny, maxx, maxy = st_extent.scan(/([\d.]+)/).map(&:first).map(&:to_f)
      min = RGeo::Cartesian.factory.point minx, miny
      max = RGeo::Cartesian.factory.point maxx, maxy
    end
    bbox.add min
    bbox.add max
    bbox
  end

  # Column "type" is a reserved name for Rails
  # SEE: https://api.rubyonrails.org/classes/ActiveRecord/Inheritance.html
  def self.rename_type_column!
    return if attribute_names.exclude? "type"

    execute_sql! "ALTER TABLE #{table_name} RENAME COLUMN type TO #{feature_name}_type; "
  end

  # Drop the table containing features
  def self.drop_table!
    execute_sql! "DROP TABLE IF EXISTS #{table_name};"
    Rails.logger.info "Dropped table #{table_name}"
  end

  def self.search_feature query, disabled_intervals, show_functional, visible_layers, forecast_bulletin = nil
    psql_search query, disabled_intervals, show_functional, visible_layers, forecast_bulletin
  end

  def self.postgres_search query, organisation
    tables = []
    i = 0
    alphabet = ("a".."z").to_a
    organisation.layers.stake.map do |l|
      l.feature_public_displays.pluck :column_name
      if "toponyme" in col_names
        tables.append "(SELECT ogc_fid, St_extent(St_transform(wkb_geometry,4326)), toponyme AS extent FROM #{l.sql_table_with_schema} )"
      elsif "numero" in col_names
        tables.append "(SELECT ogc_fid, St_extent(St_transform(wkb_geometry,4326)), numero AS extent FROM #{l.sql_table_with_schema} )"
      else
        next
      end
      i += 1
    end
    sql = %(SELECT toponyme, extent, name FROM #{tables.uniq.map.with_index do |t, i|
                                                   t + " " + alphabet[i]
                                                 end
                                                .join " UNION ALL "} WHERE name LIKE '%#{query}%' )
    execute_sql! sql
  end

  def self.psql_search term, disabled_intervals, show_functional, visible_layers, forecast_bulletin = nil
    res = search_by_attrs term, disabled_intervals, show_functional, visible_layers, forecast_bulletin
    if term.length > 12
      geocoded_features = geocode_addr term
      res += geocoded_features.map do |feature|
        feature["properties"]["isGeocoded"] = true
        feature
      end
    end
    res
  end

  def self.is_visible? feature, show_functional, disabled_intervals
    if feature["properties"][:dysfunctionment][:delay].infinite?
      show_functional
    else
      !(disabled_intervals || []).include?((feature["properties"][:dysfunctionment][:delay] / 60 / 60).to_i.to_s)
    end
  end

  def self.search_by_attrs term, disabled_intervals, show_functional, visible_layers, forecast_bulletin = nil
    Layer.imported.filter { |l| visible_layers.include?(l.id.to_s) }
         .map do |layer|
      query = layer.feature_class.where "1 = 2"
      # execute_sql!(search_by_attrs_request(term, layer, disabled_intervals, show_functional, forecast_bulletin.id)).entries

      layer.feature_class.public_attributes.each do |attr|
        condition = {}
        condition[attr] = term
        query = query.or(
          layer.feature_class.where(
            "LOWER(CAST (#{attr} as VARCHAR)) LIKE LOWER(:value)",
            value: "%#{term}%"
          )
        )
      end

      # J'ai pas reussi a le faire dans une requete SQL qui soit rapide
      query.limit(20).all.map { |feature| feature.to_custom_geojson(forecast_bulletin) }
           .filter { |f| is_visible? f, show_functional, disabled_intervals }
    end.flatten
  end

  def self.geocode_addr q
    res = GeocodingService.geocode q
    JSON.parse(res.body)["features"]
  end

  def self.conform_geometry!
    execute_sql! "SET statement_timeout TO '3min';"
    execute_sql! "UPDATE #{table_name} SET wkb_geometry=ST_Multi(ST_CollectionExtract(ST_MakeValid(wkb_geometry),3));"
  end

  def self.cleanup_geometry!
    execute_sql! "SET statement_timeout TO '3min';"
    execute_sql! "DELETE FROM #{table_name} WHERE NOT ST_IsValid(wkb_geometry);"
  end

  def self.add_center_and_bounds
    execute_sql! "SET statement_timeout TO '3min';"
    execute_sql! "ALTER TABLE #{table_name} ADD COLUMN IF NOT EXISTS center varchar(128);"
    execute_sql! "ALTER TABLE #{table_name} ADD COLUMN IF NOT EXISTS bounding_box varchar(128);"

    execute_sql! %(
      UPDATE #{table_name} b
      SET center = SUBSTRING(a.center, 7, LENGTH(a.center)-7),
          bounding_box = SUBSTRING(a.bounds, 5, LENGTH(a.bounds)-5)
      FROM (SELECT ogc_fid,
                    ST_asText(ST_transform(ST_Centroid(wkb_geometry),4326)) as center,
                    ST_extent(ST_transform(wkb_geometry,4326))::varchar(128) as bounds
            FROM #{table_name}
            GROUP BY ogc_fid, wkb_geometry) a
      WHERE a.ogc_fid=b.ogc_fid;
    )
  end

  def self.filter_inside feature
    where %(ogc_fid IN (
          SELECT a.ogc_fid
          FROM #{table_name} a
          JOIN #{feature.layer.sql_table_with_schema} b ON b.ogc_fid=#{feature.ogc_fid}
          AND st_intersects(a.wkb_geometry, b.wkb_geometry)
        ) )
  end

  def self.destroy_outside! feature
    execute_sql! "SET statement_timeout TO '3min';"

    execute_sql! %(DELETE FROM #{table_name}
        WHERE ogc_fid NOT IN (
          SELECT a.ogc_fid
          FROM #{table_name} a
          JOIN #{feature.layer.sql_table_with_schema} b ON b.ogc_fid=#{feature.ogc_fid}
          AND st_intersects(a.wkb_geometry, b.wkb_geometry)
        ) )
  end

  def self.conform_inside! feature
    execute_sql! "SET statement_timeout TO '3min';"

    execute_sql! %(UPDATE #{table_name} a
          SET wkb_geometry=St_multi(St_intersection(a.wkb_geometry, b.wkb_geometry))
          FROM  #{feature.layer.sql_table_with_schema} b WHERE b.ogc_fid=#{feature.ogc_fid}
        )

    execute_sql! %(DELETE FROM #{table_name} WHERE ST_IsEmpty(wkb_geometry)
    )
  end

  def self.generate_column column_name, source_layer, source_column
    execute_sql! "SET statement_timeout TO '10min';"

    execute_sql! "ALTER TABLE #{table_name} DROP COLUMN IF EXISTS #{column_name};"
    execute_sql! "ALTER TABLE #{table_name} ADD COLUMN #{column_name} varchar(128);"

    execute_sql! %(
      UPDATE #{table_name} a
      SET #{column_name} = b.#{source_column}
      FROM #{source_layer.sql_table_with_schema} b
      WHERE ST_Intersects(a.wkb_geometry, b.wkb_geometry)
      AND ST_Area(ST_Intersection(a.wkb_geometry, b.wkb_geometry))>4
    )
  end

  def self.create_column_if_not_exists column_name, column_type
    execute_sql! "ALTER TABLE #{table_name} ADD COLUMN IF NOT EXISTS #{column_name} #{column_type};"
  end

  def self.compute_column column_name, column_type, expression
    create_column_if_not_exists column_name, column_type

    execute_sql! "SET statement_timeout TO '3min';"
    execute_sql! %(
      UPDATE #{table_name}
      SET #{column_name} = #{expression};
    )
  end

  def self.init_configurations
    execute_sql! %(INSERT INTO "feature_configurations" (feature_id, feature_type, created_at, updated_at)
    SELECT ogc_fid, '#{name}', NOW(),NOW()
    FROM #{table_name}
    ON CONFLICT DO NOTHING
    )
    create_column_if_not_exists "feature_label", "varchar"
  end

  def self.tag_categories src_file
    headers = []
    data = []
    CSV.foreach src_file, headers: true do |row|
      headers = row.headers
      data << row.to_h
    end

    conditions_on = headers[3..].filter { |h| column_names.include? h }
    return false if conditions_on.empty?

    execute_sql! "ALTER TABLE #{table_name} DROP COLUMN IF EXISTS child_layer;"
    execute_sql! "ALTER TABLE #{table_name} ADD COLUMN child_layer varchar(128);"
    execute_sql! "ALTER TABLE #{table_name} DROP COLUMN IF EXISTS filter;"
    execute_sql! "ALTER TABLE #{table_name} ADD COLUMN filter varchar(128);"

    condition = conditions_on.map { |h| "#{h}='%{#{h}}'" }
                             .join(" AND ")

    data.each do |row|
      conditions_on.each { |h| row[h] = row[h].gsub("'", "''") if row[h].present? }
      where((condition % row.symbolize_keys).gsub("=''", " IS NULL"))
        .update_all(child_layer: row["child_layer"], filter: row["filter"]) # rubocop:disable Rails/SkipsModelValidations
    end

    true
  end

  def configuration
    FeatureConfiguration.find_or_create_by feature_id: id, feature_type: layer.feature_class_name
  end

  def label
    return feature_label if has_attribute?("feature_label") && feature_label

    layer.simple_label self
  end

  def dependent_features
    layer.feature_dependent_configs.map { |config| config.dependent_features(self).all }
         .flatten
  end

  def dependencies
    layer.feature_dependent_configs.map { |config| config.dependencies(self).all }
         .flatten
  end

  self.abstract_class = true
  self.primary_key = :ogc_fid

  def forecast_value_impacts forecast_bulletin
    forecast_bulletin.forecast_values.joins(:feature_dependency_configs).where

    feature_candidate.feature_dependency_configs.each do |config|
      right_klass = config.dependency == feature.layer
      right_instance = feature_candidate.public_send(config.feature_attribute) == feature.public_send(config.dependency_attribute)
      return true if right_klass && right_instance
    end
    false
  end

  # Loads the feature data with the given forecast. It fills the following attributes:
  # * `dysfunctions_in`: the time in days before the forecast when the feature will be dysfunctional
  # * `dynamic_properties`: the forecast values for the feature
  # * `public_values`: the public values for the feature
  # @param [ForecastBulletin] forecast
  # @param [Layerable] layerable
  # @return [FeatureClass]
  def with_forecast forecast = ForecastBulletin.last, layerable = nil
    results = feature_results.where(estimated_by: forecast)
                             #  .where(is_functional: false)
                             .order(:value_at)
                             .map do |result|
                               override = result.override
                               if override.present?
                                 result.details = override.details
                                 # overridden values are always at T0
                                 result.value_at = forecast.issued_at
                                 result.is_functional = override.is_functional
                               end
                               result
                             end
    self.dysfunctions_in = if results.first && results.first.is_functional == false
                             results.first.value_at - forecast.issued_at
                           else
                             +1.0 / 0.0 # Infinity
                           end

    self.dynamic_properties = results
    self.public_values = FeaturePublicDisplay.public_values self, forecast, layerable

    self
  end

  def affected_by? forecast_value
    forecast_value.feature == self
  end

  def forecast_values_estimated_by forecast_bulletin
    forecast_values.where forecast_bulletin:
  end

  # Returns the value of the feature at the given forecast date
  # @param [Time] forecast_date
  # @param [Hash] options
  # @option options [ForecastAlternative] :forecast_alternative
  # @option options [Integer] :time_interval
  # @return [Float]
  def forecasted_value_at forecast_date, options = {}
    fail "Forecast date must be a Time" unless forecast_date.is_a? Time

    time_interval = options[:time_interval] || 0
    forecast_date += time_interval.to_i.hours
    forecast_alternative = options[:forecast_alternative] || ForecastAlternative.first
    forecast_values.joins(:forecast_bulletin)
                   .where(forecast_bulletins: {
                            forecast_alternative:
                          },
                          occurs_at: forecast_date)
                   .first&.value
  end

  # Returns the feature as a GeoJSON
  # @return [String]
  # @example
  # Road.first.geojson # => '{"type":"Feature","geometry":{"type":"LineString","coordinates":[[...]]},"properties":{"ogc_fid":165,"name":"Rue de la Paix","...}}'
  def geojson
    execute_sql!(
      "SELECT ST_AsGeoJSON(ST_transform(wkb_geometry, 4326)) AS geojson FROM #{self.class.table_name} WHERE ogc_fid = #{ogc_fid} LIMIT 1;"
    ).rows.flatten.first
  end

  def update_geometry_from_geojson geojson_geometry
    sql = <<~SQL
      UPDATE #{self.class.table_name}
      SET wkb_geometry = ST_Transform(ST_SetSRID(ST_GeomFromGeoJSON($1), 4326), 3857),
          geometry_updated_at = NOW()
      WHERE ogc_fid = $2
      RETURNING ogc_fid
    SQL

    binds = [
      ActiveRecord::Relation::QueryAttribute.new("geojson", geojson_geometry.to_json, ActiveModel::Type::String.new),
      ActiveRecord::Relation::QueryAttribute.new("ogc_fid", ogc_fid, ActiveModel::Type::Integer.new)
    ]

    result = execute_sql! sql, binds

    result.rows.any?
  end

  # Returns the feature as a GeoJSON with forecast data
  # @param [ForecastBulletin] forecast
  # @param [Layerable] layerable
  # @return [Hash] the feature as a GeoJSON hash
  # @example
  # Road.first.to_custom_geojson # => '{"type":"Feature","geometry":{"type":"LineString","coordinates":[[...]]},"properties":{"ogc_fid":165,"name":"Rue de la Paix","...}}'
  def to_custom_geojson forecast = nil, layerable = nil
    with_forecast forecast, layerable
    hash = JSON.parse geojson
    hash["properties"] ||= {}
    hash["properties"].merge! attributes
    hash["properties"].merge!(
      dysfunctionment: {
        delay: dysfunctions_in
      },
      projection: layer.projection,
      ruby: RGeo::GeoJSON.encode(wkb_geometry),
      layer_id: layer.id,
      dynamic_properties:,
      public_values:
    )
    hash
  end

  def to_simple layerId
    {id:, layerId:, label:}
  end

  def layer
    Rails.logger.silence Logger::INFO do
      super || self.class.layer
    end
  end

  # Tries to get a human readable ID
  # @return [String]
  # @example
  # Road.first.to_s # => "Rue de la Paix"
  def to_s
    %i[public_name name].each do |attr|
      return public_send attr if respond_to? attr
    end
    return identifier if identifier

    public_send self.class.primary_key
  end

  # Gets the identifier of the feature
  # @return [String]
  # @example
  # Road.first.identifier # => "Rue de la Paix"
  def identifier
    unless feature_identifier_attribute
      Rails.logger.warn "feature_identifier_attribute is not defined for #{self.class}"
    end
    public_send(feature_identifier_attribute || self.class.primary_key)
  end

  # Gets valuable attributes to display
  # @return [Array<String>]
  # @example
  # Road.first.attributes # => ["ogc_fid", "name", "type", "wkb_geometry", "created_at", "updated_at"]
  # Road.first.attribute_names_without_geom # => ["ogc_fid", "name", "type", "created_at", "updated_at"]
  def attribute_names_without_geom
    attribute_names - GEOM_ATTR - DT_ATTR
  end

  def public_feature_names
    feature_public_displays.pluck :column_name
  end
end
