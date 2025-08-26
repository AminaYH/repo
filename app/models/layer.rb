# frozen_string_literal: true

# == Schema Information
#
# Table name: layers
#
#  id                                                                                         :bigint           not null, primary key
#  attributions                                                                               :text
#  encoding                                                                                   :string
#  feature_class_name                                                                         :string
#  feature_identifier_attribute(The name of the attribute that uniquely identifies a feature) :string
#  feature_type                                                                               :string
#  filename                                                                                   :string
#  format                                                                                     :string           default("image/png8")
#  geometry_type                                                                              :string
#  geoserver_query(Geoserver query)                                                           :text
#  group_options                                                                              :jsonb
#  groupped_in                                                                                :string
#  import_progress                                                                            :float
#  is_imported                                                                                :boolean          default(FALSE)
#  is_resource                                                                                :boolean          default(FALSE), not null
#  is_visible_by_default                                                                      :boolean          default(TRUE)
#  label_format                                                                               :string
#  layers                                                                                     :text
#  locale                                                                                     :string           default("LATIN1")
#  name                                                                                       :string
#  opacity_by_default                                                                         :float            default(1.0)
#  paint                                                                                      :json
#  parent_filter                                                                              :string
#  projection                                                                                 :string
#  reference_level                                                                            :float
#  reference_type                                                                             :string
#  schema                                                                                     :string
#  source_url                                                                                 :string
#  sql_table                                                                                  :string
#  sql_view                                                                                   :text
#  tiled                                                                                      :boolean          default(TRUE)
#  uuid                                                                                       :uuid             not null
#  version                                                                                    :string           default("1.1.1")
#  workspace                                                                                  :string
#  z_index                                                                                    :integer          default(1)
#  zoom_level                                                                                 :integer
#  created_at                                                                                 :datetime         not null
#  updated_at                                                                                 :datetime         not null
#  forecastable_model_id                                                                      :bigint
#  layer_source_id                                                                            :bigint
#  layer_type_id                                                                              :bigint
#  organisation_id                                                                            :bigint
#  original_layer_id(Original layer)                                                          :bigint
#  reference_id                                                                               :bigint
#
# Indexes
#
#  index_layers_on_forecastable_model_id  (forecastable_model_id)
#  index_layers_on_layer_source_id        (layer_source_id)
#  index_layers_on_layer_type_id          (layer_type_id)
#  index_layers_on_organisation_id        (organisation_id)
#  index_layers_on_original_layer_id      (original_layer_id)
#  index_layers_on_reference              (reference_type,reference_id)
#
# Foreign Keys
#
#  fk_rails_...  (forecastable_model_id => forecastable_models.id)
#  fk_rails_...  (organisation_id => organisations.id)
#  fk_rails_...  (original_layer_id => layers.id)
#

class Layer < ApplicationRecord
  include IconUploadable

  # @return [[String]] The hidden attributes
  HIDDEN_ATTRIBUTES = %w[gid __gid geom layer_id].freeze
  # @return [Symbol] The filetype Shapefile
  SHAPEFILE_TYPE = :shapefile
  # @return [Symbol] The filetype GeoJSON
  GEOJSON_TYPE = :geojson
  # @return [String] The default proejction used if none is defined
  DEFAULT_GEOJSON_PROJECTION = "EPSG:4326"
  # @return [Regexp] The regexp to validate period JSON
  PERIODS_REGEXP = /^\[({from:\s*\d+,\s*to:\s*\d+},?\s?)+\]$/
  # @return [String] The regexp to validate period JSON on Geoserver
  JAVA_PERIODS_REGEXP = PERIODS_REGEXP.to_s.gsub(/([{,}])/, '\\\\\1')
  # @return [String[]] The valid export formats
  VALID_EXPORT_FORMATS = %w[geojson shp].freeze
  # @return [String] The multipoint geometry type
  MULTIPOINT_GEOMETRY_TYPE = "MULTIPOINT"

  VALID_GEOMETRY_TYPES = %w[
    fill
    line
    symbol
    circle
    heatmap
    fill-extrusion
    raster
    raster-dem
    hillshade
    model
    background
    sky
    slot
  ].freeze

  attr_accessor :skip_importing_file,
                :skip_geoserver_management,
                :marked_for_import,
                :force_sync_jobs,
                :suspend_tegola_update
  attr_writer :feature_class

  after_initialize :set_default_geoserver

  belongs_to :layer_source, optional: true
  belongs_to :layer_type
  belongs_to :original_layer, class_name: "Layer", optional: true
  belongs_to :organisation

  has_one :layer_style, dependent: :destroy
  has_one_attached :shapefile, dependent: :destroy

  belongs_to :reference, optional: true, dependent: nil, polymorphic: true
  has_many :feature_variables, dependent: :destroy
  has_many :children_layers,
           lambda {
             joins(:layer_source).where(layer_sources: {name: "Child layer"})
           },
           class_name: "Layer",
           foreign_key: :original_layer_id,
           dependent: :destroy
  has_many :derived_layers,
           lambda {
             joins(:layer_source).where(layer_sources: {name: "Derived layer"})
           },
           class_name: "Layer",
           foreign_key: :original_layer_id,
           dependent: :destroy
  has_many :feature_dependency_configs, dependent: :destroy, class_name: "FeatureDependencyConfig", inverse_of: :layer
  has_many :feature_dependent_configs,
           foreign_key: :dependency_id,
           class_name: "FeatureDependencyConfig",
           dependent: :destroy
  has_many :dependent_layers, through: :feature_dependent_configs, class_name: "Layer", source: :layer
  has_many :dependencies, through: :feature_dependency_configs, class_name: "Layer", source: :dependency
  has_many :feature_public_displays, dependent: :destroy, as: :layer
  has_many :features, class_name: proc { |layer| layer.feature_class } # rubocop:disable Rails/ReflectionClassName,Rails/HasManyOrHasOneDependent
  has_many :implied_threats, dependent: :destroy, class_name: "FeatureThreat", inverse_of: :scenario
  belongs_to :forecastable_model, optional: true

  has_and_belongs_to_many :maps

  before_validation :find_projection, if: proc { |layer| layer.is_imported? && layer.projection.blank? }
  before_validation :set_feature_class_name, if: proc { |layer| layer.is_imported? || layer.child? }
  before_validation :sanitize_group_options
  before_validation :set_default_values
  before_validation :set_generate_geoserver_query

  before_save :mark_for_import!, if: :importable?, unless: :skip_importing_file
  before_save :mark_as_updated_if_icon_changes

  after_save_commit :add_to_map
  after_save_commit :import_file!, if: :importable?
  after_save_commit :generate_layer_style!, if: -> _layer { layer_style&.obsolete? }
  after_save_commit :create_child_indexes, if: :original_layer
  after_save_commit :update_tegola, if: -> { :original_layer && !:suspend_tegola_update }

  before_destroy :delete_geoserver_layer!, if: :is_imported?
  before_destroy :purge_threats!
  after_destroy :delete_shapefile!, if: :is_imported?

  validates :name, presence: true
  validates :sql_table, presence: true, if: -> layer { layer.is_imported? || layer.dynamic? }
  validates :feature_class_name, presence: true, uniqueness: true, if: :is_imported? || :child?
  validates :reference_level,
            uniqueness: {scope: %i[reference_type reference_id forecastable_model organisation]},
            if: -> layer { layer.scenario? }
  validates :projection, presence: true, if: :is_imported?
  # validate :group_options_valid, if: :is_imported?
  validates :geometry_type, inclusion: {in: VALID_GEOMETRY_TYPES}, allow_blank: true
  validate :paint_valid

  scope :imported, -> { where is_imported: true }
  scope :children,
        lambda {
          joins(:layer_source).where(layer_sources: {name: "Child layer"}).where.not(original_layer_id: nil)
        }
  scope :derived,
        lambda {
          joins(:layer_source).where(layer_sources: {name: "Derived layer"}).where.not(original_layer_id: nil)
        }
  scope :background, -> { joins(:layer_type).where(layer_types: {name: "background"}) }
  scope :dynamic, -> { joins(:layer_type).where(layer_types: {name: "dynamic"}) }
  scope :static, -> { joins(:layer_type).where(layer_types: {name: "static"}) }
  scope :stake, -> { joins(:layer_type).where(layer_types: {name: "stake"}) }
  scope :scenario, -> { joins(:layer_type).where(layer_types: {name: "scenario"}) }
  scope :provider, -> { joins(:layer_type).where(layer_types: {name: "provider"}) }
  scope :adress, -> { joins(:layer_type).where(layer_types: {name: "adress"}) }
  scope :acting_as_resource, -> { where is_resource: true }
  scope :ofType, -> type { joins(:layer_type).where(layer_types: {name: type}) }
  scope :aggregated, -> { joins :layer_aggregations }
  scope :ordered_for_display,
        lambda {
          display_layer_order = Arel.sql(
            %(
        CASE layer_type_id
          WHEN #{LayerType.background.id} THEN 1
          WHEN #{LayerType.static.id} THEN 2
          WHEN #{LayerType.stake.id} THEN (CASE geometry_type WHEN 'symbol' THEN 7 ELSE 4 END)
          WHEN #{LayerType.scenario.id} THEN 5
          WHEN #{LayerType.dynamic.id} THEN (CASE geometry_type WHEN 'line' THEN 3 ELSE 6 END)
          ELSE 6
        END)
          ).freeze
          order display_layer_order
        }

  delegate :calculate_bbox, to: :feature_class
  delegate :static?, :dynamic?, :background?, to: :layer_type

  alias parent original_layer

  # Returns the forecastables layers
  # @return [Array<Layer>] The forecastables layers
  def self.forecastable
    provider.filter do |layer|
      forecastable = layer.feature_class.table_exists?
      layer.feature_class.connection
      forecastable
    end
  end

  def self.feature_class_tables
    Layer.all.where("name IS NOT NULL").map { |layer| layer.feature_class.table_name }
  end

  @importable = nil
  def importable?
    return @importable unless @importable.nil?

    @importable = !skip_importing_file && shapefile.attached? && shapefile.analyzed? &&
                  (shapefile.created_at.nil? || ((Time.zone.now - shapefile.created_at) < 30)) &&
                  (import_progress.nil? || import_progress.zero? || import_progress == 100)
    @importable
  end

  def generate_layer_style!
    create_default_style! if layer_style.blank?
    LayerStylePublisherJob.perform_later layer_style
  end

  #
  # Human readable identifier
  #
  # @return [String] The identifier
  #
  def to_s
    name
  end

  def features_by_ids feature_ids
    feature_class.where ogc_fid: feature_ids
  end

  # Returns the layer's geometry types
  # @return [Array<String>] The geometry types
  # @return [nil] If the layer is not imported
  # @return [nil] If the layer has no geometry
  # @example
  #   layer.geometry_types
  #   # => ["MULTIPOLYGON", "POINT"]
  def geometry_types
    @geometry_types ||= feature_class.table_exists? ? feature_class.geometry_types : []
  end

  # Calculates the layer's bounding box
  # @return [Array<Float>] The bounding box
  def calculate_bbox
    feature_class.table_exists? && feature_class.calculate_bbox
  end

  # The icon dispayed on the map UI
  # @return [String] The icon name
  def map_icon
    icon.attached? ? icon.filename.base : "default"
  end

  # Creates the default style for the layer
  # @return [LayerStyle] The default style
  def create_default_style!
    return if layer_style.present?

    style = LayerStyle.new layer: self, rules: []
    style.rules << LayerStyleRule.new(name: "TimeRelated", style: {fill: LayerStyle::TIME_BASED_COLOR}) if dynamic?
    style.save!
  end

  #
  # Tells if this layer is a scenario layer made for displaying enveloppes
  #
  # returns true if layer is a scenario, false otherwise.
  #
  def scenario?
    Rails.logger.silence Logger::INFO do
      layer_type && layer_type.name == "scenario"
    end
  end

  def export format = "geojson"
    validate_export_format! format
    LayerManager.new(self).export(format)
  end

  def export_file_name format = "geojson"
    validate_export_format! format
    shapefile.blob.filename.to_s.gsub(/\.[^\.]+/, "_keyros.#{format}.zip")
  end

  def validate_export_format! format
    return if VALID_EXPORT_FORMATS.include? format

    fail ExportFormatNotSupported, "Format not supported"
  end

  ###
  # @description: Duplicate a layer
  # @param {any}:
  # @return {any}:
  ###
  def duplicate! new_name, organisation, geofilter_feature = nil, buffer = 0, fa_icon = nil, simplify = false
    new_layer = dup
    new_layer.name = new_name
    new_layer.uuid = SecureRandom.uuid

    new_layer.organisation = organisation
    new_layer.workspace = organisation.workspace
    new_layer.schema = organisation.workspace
    new_layer.layers = new_layer.layers_value
    new_layer.sql_table = new_layer.feature_collection_name
    new_layer.feature_class_name = new_layer.generate_feature_class_name
    new_layer.feature_type = new_layer.sql_table
    new_layer.fa_icon = fa_icon if fa_icon

    execute_sql! "SET statement_timeout TO '3min';"
    sql = %(
      SELECT a.* INTO #{organisation.workspace}.#{new_layer.sql_table}
      FROM #{sql_table_with_schema} a
      )
    if geofilter_feature
      sql += %(
        JOIN #{geofilter_feature.layer.sql_table_with_schema} b ON b.ogc_fid=#{geofilter_feature.ogc_fid}
        AND st_intersects(a.wkb_geometry, ST_Buffer(#{simplify ? ("ST_simplify(b.wkb_geometry," + (buffer.abs * 10).to_s + ")") : "b.wkb_geometry"}, #{buffer}))
      )
    end
    execute_sql! sql
    new_layer.save!
    duplicate_public_display new_layer
    new_layer.features.update_all layer_id: new_layer.id
    new_layer
  end

  def duplicate_public_display new_layer
    new_layer.feature_public_displays << feature_public_displays.map(&:dup)
  end

  def child_attributes new_layer
    new_layer.assign_attributes(
      uuid: SecureRandom.uuid,
      original_layer: child? ? original_layer : self,
      layer_source: LayerSource.child_default,
      is_imported: false
    )
  end

  def prune_group_options
    return unless group_options

    groups = []
    group_options.each do |option|
      # TODO: Exception, generalize to any quote in the filtering word
      filter = option["filter"]
      filter = filter.gsub(/(?<=').*?(').*?(?=.*')/) { |match| match + "'" } if filter.is_a? String
      filter = "#{filter[1]}#{filter[0].gsub "==", "="}'#{filter[2].gsub "'", "''"}'" if filter.is_a? Array
      groups += [option] if features.where(filter).exists?
    end

    update group_options: groups
  end

  def make_child attributes = {}
    new_layer = dup
    filter = attributes.delete :filter
    new_layer.assign_attributes attributes

    child_attributes new_layer

    new_layer.parent_filter = parent_filter ? "#{parent_filter} AND #{filter}" : (filter || "1=1")
    begin
      features.where(filter).exists?
    rescue StandardError
      new_layer.parent_filter = parent_filter || "1=1"
    end

    new_layer.icon.attach icon.blob unless attributes[:fa_icon]
    new_layer.save!
    new_layer.prune_group_options
    duplicate_public_display new_layer
    new_layer
  end

  ###
  # @description: Queued job about this layer
  # @return {array}: array of jobs
  ###
  def queued_job
    Resque.peek(:default, 0, 100)
          .select do |job|
      job["args"].any? do |arg|
        arg["arguments"].any? { |argument| argument && argument["_aj_globalid"] == to_global_id.to_s }
      end
    end
  end

  ###
  # @description: Queued job about this layer
  # @return {array}: array of jobs
  ###
  def running_jobs
    Resque.working.map(&:job)
          .select do |job|
      job["payload"].present? && job["payload"]["args"].any? do |arg|
        arg["arguments"].any? { |argument| argument && argument["_aj_globalid"] == to_global_id.to_s }
      end
    end
  end

  ###
  # @description: Running job class names about this layer
  # @return {array}: array of job class names
  ###
  def running_job_class_names
    running_jobs.map { |job| job["payload"]["args"] }
                .flatten
                .map { |arg| arg and arg["job_class"] }
  end

  def queued_job_class_names
    queued_job.map { |job| job["args"] }
              .flatten
              .map { |arg| arg and arg["job_class"] }
  end

  def import_running?
    running_job_class_names.include? LayerImporter.to_s
  end

  def import_queued?
    queued_job_class_names.include? LayerImporter.to_s
  end

  def ready?
    !import_running? && !import_queued?
  end

  def child?
    Rails.logger.silence(Logger::INFO) { layer_source && layer_source.name == "Child layer" && !parent.nil? }
  end

  def derived?
    Rails.logger.silence(Logger::INFO) { layer_source && layer_source.name == "Derived layer" && !parent.nil? }
  end

  def oldest_parent
    lay = self
    lay = lay.parent while lay.parent
    lay
  end

  def legend_colors
    layer_style&.legend_colors
  end

  #
  # Returns the feature type view model name, based on the layer name
  #
  # @return [String] The feature type view model name
  #
  def feature_view_class_name
    feature_class_name and "#{feature_class_name}View"
  end

  #
  # Returns the name of the table in PostgreSQL, including its schema
  #
  # @return [String] The full table name
  #
  def sql_table_with_schema
    if child?
      @sql_table_with_schema ||= parent.sql_table_with_schema
      return @sql_table_with_schema
    end

    return unless schema && sql_table

    @sql_table_with_schema ||= "#{schema.inspect}.#{sql_table.inspect}"
  end

  #
  # Returns the feature type model class
  #
  # @return [FeatureClass] The feature type model class
  #
  def feature_class
    # this breaks some previous execution when launching the services
    # raise "External layers cannot have feature_class" unless is_imported?

    @feature_class = if child?
                       parent.feature_class.where parent_filter
                     else
                       create_feature_class_object feature_class_name, sql_table_with_schema
                     end
  end

  #
  # Return all the features included by the layer
  # Is paginated using Kaminari
  #
  # @return [FeatureClass] The features
  #
  def features page = nil, page_size = nil
    return feature_class.all if page.nil? || page_size.nil?

    page_features = feature_class.page(page.to_i).per_page(page_size.to_i).all
    page_features.nil? ? [] : page_features
  end

  #
  # Returns features of which an attribute resembles given string when converted
  #
  # @return [FeatureClass the features]
  #
  def features_with_id _id
    feature_class.all
  end

  #
  # Returns the feature type view model
  #
  # @return [FeatureClass] The view model
  #
  def feature_class_view
    @feature_class_view = create_feature_class_object feature_view_class_name, view_name_with_schema
  end

  def feature_class_name
    cname = "#{(I18n.transliterate(name) || name).gsub(/\W/, "_").camelize}Feature"
    cname = (I18n.transliterate(schema) || schema).gsub(/\W/, "_").camelize.to_s + cname unless schema.nil?
    cname
  rescue StandardError
    Rails.logger.error "Error while creating feature class name for layer #{name}"
  end

  #
  # Create a Rails model for the features of the layer
  #
  # @param [String] klass The model name
  # @param [String] table_name The PostgreSQL table name
  #
  # @return [FeatureClass] The features model
  #
  def create_feature_class_object klass, table_name
    # Rails.logger.info "Creating feature class #{klass} #{table_name}"
    return klass.constantize if Object.const_defined? klass

    c = Class.new FeatureClass do
      self.table_name = table_name
      # Force primary key, otherwise it will be 'id'
      self.primary_key = FeatureClass.primary_key
      # self.displayed_attributes = feature_displayed_attributes
    end

    Object.const_set klass, c
    #    c.establish_connection(self.class.connection_db_config).connection
    klass.constantize
  end

  #
  # Returns the visible attributes of the layer features
  #
  # @return [[String]]] The attribute names
  #
  def feature_attribute_names
    feature_class.attribute_names.filter { |attr| HIDDEN_ATTRIBUTES.exclude? attr }
                 .sort
  end

  def feature_searchable_attributes
    feature_public_displays.where(searchable: true).pluck :attribute_name
  end

  def feature_displayed_attributes
    feature_public_displays.pluck :attribute_name
  end

  def search_features query, format, bonus = 0
    attrs = feature_searchable_attributes
    all_attrs = feature_attribute_names
    attrs.push "toponyme" if all_attrs.include? "toponyme"
    lbl_attrs = feature_displayed_attributes - %w[center bounding_box]

    query_term = I18n.transliterate query.sub "'", "''"

    num = nil
    if format == "adress"
      m = query_term.match(/\d+/)
      if m
        num = m[0]
        query_nonum = query_term.sub num, ""
      else
        num = 1
      end
    end
    searched = "(" + attrs.map { |c| "COALESCE(unaccent(#{c}::varchar) || ' ', '')" }
                          .join("||") + ")"
    where = query_term.length > 8 ? "#{searched} % '#{query_term}'" : "#{searched} ILIKE '%#{query_term}%'"
    where = "(1=0)" if attrs.empty?
    where = "#{searched} % '#{query_nonum}'" if num

    label = "(" + lbl_attrs.map { |c| "COALESCE(#{c}::varchar || ' ', '')" }
                           .join("||") + ")"
    label = label_as_sql if label_format

    order = "(#{searched} <-> '#{query_term}')"
    order = "0" if attrs.empty?
    order += " - #{bonus} " if bonus.nonzero?
    attrs = feature_displayed_attributes
    attrs.push "center" if all_attrs.include? "center"
    attrs.push "bounding_box" if all_attrs.include? "bounding_box"

    results = features.where where
    results = results.where("numero = #{num}") if num

    label = "''" if label.to_s == ""

    results.select "#{label} as label, #{id} as layer_id, '#{feature_class.name}' as type, #{order} as rank, ogc_fid as id"
  end

  def label_as_sql
    label = "''"
    if label_format
      label = label_format.split("}")
                          .map { |a| a.split("%") }
                          .flatten
                          .reject(&:empty?)
                          .map do |e|
                            if e[0] == "{"
                              e.sub("{", "COALESCE(") + "::varchar, '')"
                            else
                              "'" + e + "'"
                            end
                          end
    end
    label = label.join " || "
    label = "''" if label.empty?
    label = "COALESCE(feature_label, #{label})" if features.attribute_names.include? "feature_label"
    label
  end

  def base_feature_type
    parent.nil? ? feature_class_name : parent.feature_class_name
  end

  def map_format feature, attrs
    attrs ||= feature_displayed_attributes + (feature_attribute_names.include?("center") ? ["center"] : []) + (feature_attribute_names.include?("bounding_box") ? ["bounding_box"] : [])

    res = {}
    res["id"] = feature.ogc_fid
    res["rank"] = feature["rank"].to_f
    res["label"] = simple_label feature
    res["source"] = tegola_map maps.first ? maps.first.slug : ""
    res["sourceLayer"] = layers
    res["featureType"] = base_feature_type
    res["layerName"] = name
    res["layerId"] = id
    res["properties"] = attrs.index_with { |a| feature[a] }
    res["properties"]["label"] = res["label"]
    res
  end

  def simple_label feature
    return (label_format % feature.as_json.symbolize_keys) if label_format

    (feature_displayed_attributes - %w[center bounding_box]).map { |a| feature[a] }
                                                            .join(" - ")
                                                            .gsub(/^[\s-]+/, "")
                                                            .gsub(/[\s-]+$/, "")
  end

  #
  # Detects the projections of the Shapefile
  #
  # @return [String] The projection (eg: "EPSG:4235")
  #
  def extract_epsg_from_prj
    throw "Shapefile not found" if shapefile.blank?

    code = LayerManager.new(self).epsg
    self.projection = code
  rescue RestClient::InternalServerError
    raise Layer::EpsgNotFound, "Cannot get EPSG code"
  end

  #
  # Returns the code of the EPSG projection
  #
  # @return [String] The EPSG projection number (eg: "4325")
  #
  def projection_code
    projection.split(":").last
  end

  #
  # Returns the code of the EPSG projection
  # @return [Integer] The EPSG projection number (eg: "EPSG:4325")
  # @return [nil] If the projection is not set
  def projection_code_number
    Integer projection_code
  end

  # @return [Hash] The geoservers' layer definition
  # @return [nil] If the layer is not set
  def geoserver_definition
    GeoserverService.new(self).layer_definition
  end

  #
  # Detects the layer projection. If layer is created from GeoJSON, it uses the default GeoJSON projection.
  #
  # @return [<Type>] <description>
  #
  def detect_projection
    case shapefile_type
      when GEOJSON_TYPE
        self.projection = DEFAULT_GEOJSON_PROJECTION
      when SHAPEFILE_TYPE
        extract_epsg_from_prj
    end
  end

  #
  # Detects the file type of the layer
  #
  # @return [<Type>] <description>
  #
  def shapefile_type
    with_layer_file { |file| shapefile_file_type file }
  end

  #
  # Block to manipulate the uploaded file
  #
  # @return [nil] nil
  #
  def with_layer_file(&)
    if attachment_changes["shapefile"]
      io_file = attachment_changes["shapefile"].attachable.try :tempfile
      io_file ||= attachment_changes["shapefile"].attachable[:io]
      return yield io_file
    end

    fail Errno::ENOENT unless shapefile.attached?

    shapefile.open(&)
  end

  #
  # Detects the uploaded file type
  #
  # @param [File] file The uploaded file
  #
  # @return [Symbol] The file type
  #
  def shapefile_file_type file
    type_found = data_type file.path
    return type_found if type_found.present?

    return unless File.extname(file.path) == ".zip"

    Zip::File.open file.path do |zip_file|
      # Handle entries one by one
      zip_file.each do |entry|
        type_found = data_type entry.name
        return type_found if type_found
      end
      # If no type was returned then type was notfound and it should break.
      fail "No shapefile was found."
    end
  end

  #
  # Detects the file type based on its extension
  #
  # @param [String] file The filename
  #
  # @return [Sybol] The file type
  #
  def data_type file
    case File.extname file
      when ".shp"
        SHAPEFILE_TYPE
      when ".geojson", ".json"
        GEOJSON_TYPE
    end
  end

  #
  # Returns the content of the first file with the given extensions in the uploaded zip file
  #
  # @param [String] extension The file extension
  #
  # @return [String] The content of the file
  #
  def read_shapefile_part extension
    with_layer_file do |file|
      if File.extname(file.path) == ".zip"
        Zip::File.open file.path do |zip_file|
          # Handle entries one by one
          zip_file.each do |entry|
            next unless File.extname(entry.name) == extension

            return entry.get_input_stream.read
          end
        end
      end
    end

    throw "File not found"
  end

  # @description: Returns an array of attributes to be retrieved by Geoserver for layer style
  # @return [Array] The attributes that may be used
  def extra_attributes_from_style
    layer_style ? layer_style.sql_query_attributes : []
  end

  # @description: Returns an array of attributes to be retrieved by Geoserver for layer group
  # @return [Array] The attributes that may be used
  def extra_attributes_from_group_options
    (group_options || []).map { |group_option| "CAST(#{group_option} AS varchar) AS #{group_option}" }
  end

  def value_groups
    return [] unless group_options.present? || layer_source.is_child_default?

    Rails.cache.fetch "layer_#{id}/#{updated_at}/value_groups" do
      feature_class.select(group_options.first).distinct.all.map(&:"#{group_options.first}").compact.uniq.sort
    rescue StandardError => error
      Rails.logger.error "Error while getting value groups for layer #{name}: #{error.message}"
      []
    end
  end

  def group_option_feature_for group_option
    return unless group_options.present? || layer_source.is_child_default?

    Rails.cache.fetch "layer_#{id}/#{updated_at}/group_option_feature_for/#{group_option}" do
      feature_class.where(group_options.first => group_option).first
    end
  end

  # @description: Returns an array of attributes to be retrieved by Geoserver
  # @return [Array] The attributes that may be used
  def extra_query_attributes
    q = (extra_attributes_from_style + extra_attributes_from_group_options).uniq
    q.map { |select_part| FeatureResultOverride.override_select_query_part select_part }
  end

  # @description: Returns an array of attribute names to be retrieved by Geoserver
  # @return [Array] The attribute names that may be used
  def extra_query_attribute_names
    ((layer_style&.used_attributes || []) + (group_options || [])).uniq
  end

  def extra_attributes
    ((layer_style&.used_attributes || []) + (group_options || [])).uniq
  end

  def extra_geoserver_query_attributes options = {}
    return "" if extra_query_attributes.empty?

    query = []
    query << ", " if options[:comma_before]
    query << extra_query_attributes.join(", ")
    query << ", " if options[:comma_after]
    query.join
  end

  def extra_geoserver_query_attribute_names options = {}
    return "" if extra_query_attribute_names.empty?

    query = []
    query << ", " if options[:comma_before]
    query << extra_query_attribute_names.map(&:downcase).map(&:inspect).join(", ")
    query << ", " if options[:comma_after]
    query.join
  end

  def extra_geoserver_attributes options = {}
    return "" if extra_query_attributes.empty?

    query = []
    query << ", " if options[:comma_before]
    query << extra_attributes.map(&:downcase).join(", ")
    query << ", " if options[:comma_after]
    query.join
  end

  #
  # Relies on the latest feature results to find features' additional attributes
  #
  # @return [Array] an array of attributes as strings
  #
  def feature_result_attributes
    execute_sql!(
      "
      SELECT details
      FROM \"projections\".\"feature_results\"
      LEFT OUTER JOIN #{view_name_with_schema}
        ON \"feature_results\".\"feature_id\" = #{view_name_with_schema}.\"#{feature_class.primary_key}\"
      ORDER BY \"feature_results\".\"created_at\" DESC LIMIT 1
        "
    ).first["details"]
  end

  #
  # The generates SQL view query
  # TODO: Obsolete, views ar note required in V2.
  #
  # @return [String] The query
  #
  def calculate_sql_view
    "SELECT #{feature_class.primary_key},
    #{extra_geoserver_query_attributes comma_after: true}
    wkb_geometry
    FROM #{sql_table_with_schema};"
  end

  def dynamic_geoserver_query
    %(SELECT #{feature_class.primary_key},
    wkb_geometry::geometry AS wkb_geometry,
    #{extra_geoserver_query_attribute_names comma_after: true}
    interval_disabled,
    array_to_string(disabled_intervals::VARCHAR[], ', ') AS disabled_intervals,
    is_functional,
    is_overridden,
    CASE WHEN NOT is_functional AND is_overridden THEN 0
         ELSE ROUND(COALESCE(will_dys_in, -1))::numeric::integer
    END
    AS will_dys_in
    FROM (
      SELECT ogc_fid,
        %show_functional%::boolean as show_functional,
        #{extra_geoserver_query_attributes comma_after: true}
        wkb_geometry,
        (feature_result_overrides.id IS NOT NULL) AS is_overridden,
        feature_results.value_at AS value_at,
        forecast_bulletins.issued_at AS forecasted_at,
        COALESCE(feature_result_overrides.is_functional, feature_results.is_functional) as is_functional,
        CASE WHEN COALESCE(feature_result_overrides.is_functional, feature_results.is_functional) THEN -1
        ELSE ((EXTRACT(EPOCH FROM feature_results.value_at) - EXTRACT(EPOCH FROM forecast_bulletins.issued_at))/3600)::numeric::integer
        END
        AS will_dys_in,
        ARRAY%disabled_intervals%::INTEGER[] AS disabled_intervals,
        ((EXTRACT(EPOCH FROM feature_results.value_at) - EXTRACT(EPOCH FROM forecast_bulletins.issued_at))/3600)::numeric::integer = ANY(ARRAY%disabled_intervals%::INTEGER[]) AS interval_disabled
      FROM #{view_name_with_schema}
        LEFT OUTER JOIN "projections"."feature_results" AS "feature_results"
          ON "feature_results"."feature_id" = #{view_name_with_schema}."#{feature_class.primary_key}"
          AND "feature_results"."feature_type" = '#{feature_class.name}'
          AND "feature_results"."estimated_by_type" = 'ForecastBulletin'
          AND "feature_results"."estimated_by_id" = %forecast_bulletin_id%
        INNER JOIN "projections"."forecast_bulletins" AS "forecast_bulletins"
          ON forecast_bulletins.id = "feature_results"."estimated_by_id"
        LEFT OUTER JOIN "projections"."feature_result_overrides" AS "feature_result_overrides"
          ON "feature_results"."feature_result_override_id" = "feature_result_overrides"."id"
      WHERE COALESCE(feature_result_overrides.is_functional, feature_results.is_functional) IS NOT NULL
    ) AS subquery
    WHERE (NOT is_functional AND NOT interval_disabled) OR (is_functional AND show_functional))
  end

  # SQL query for geoserver to generate a static layer
  # @return [String] The query
  def static_geoserver_query
    conditions = ["%show_static%::boolean"]
    if group_options.present?
      conditions << %((
        CASE WHEN '%layer_filter%'::varchar = ''''::varchar THEN true
        ELSE LOWER(CONCAT(#{group_options.first}, '@', #{group_options.second})) = ANY('{%layer_filter%}')
        END
      ))
    end
    %(SELECT #{feature_class.primary_key},
      #{extra_geoserver_query_attributes comma_after: true}
      wkb_geometry::geometry AS wkb_geometry,
      %show_static%::boolean as show_static
      FROM #{view_name_with_schema}
      WHERE #{conditions.join " AND "}
    )
  end

  def provider_geoserver_query
    %(SELECT #{feature_class.primary_key},
      #{extra_geoserver_query_attribute_names comma_after: true}
      wkb_geometry::geometry AS wkb_geometry
      FROM (
        SELECT #{feature_class.primary_key},
          #{extra_geoserver_query_attributes comma_after: true}
          %show_provider%::boolean as show_provider,
          wkb_geometry
        FROM #{view_name_with_schema}
      ) AS subquery
      WHERE show_provider)
  end

  def scenario_geoserver_query
    %(SELECT #{feature_class.primary_key},
      #{extra_geoserver_query_attribute_names comma_after: true}
      wkb_geometry::geometry AS wkb_geometry
      FROM (
        SELECT #{feature_class.primary_key},
        #{extra_geoserver_query_attributes comma_after: true}
        wkb_geometry
        FROM #{view_name_with_schema}
      ) AS subquery)
  end

  #
  # The query that Geoserver must use to generate the layer images.
  #
  # @param [[Hash]] periods The periods to include (optional)
  #
  # @return [String] The query
  #
  # Is_functional does not exist on complex features
  def generate_geoserver_query
    feature_class.reset_column_information # Needed to get the correct column names
    if layer_type.blank?
      Rails.logger.error "Layer type is null"
      return ""
    end

    case layer_type.name
      when "dynamic"
        dynamic_geoserver_query
      when "static"
        static_geoserver_query
      when "provider"
        provider_geoserver_query
      when "scenario"
        scenario_geoserver_query
      when "background"
      # N/A
      when "stake"
      # N/A
      when "adress"
      # N/A
      else
        Rails.logger.error "Unknown layer type: #{layer_type.name}"
    end
  end

  # # Writes the geoserver SQL query
  # # @return [String] The SQL query
  def set_generate_geoserver_query
    self.geoserver_query = generate_geoserver_query
  end

  # # Saves the geoserver SQL query into the model
  # # @return [Layer] the updated model
  def generate_geoserver_query!
    set_generate_geoserver_query
    save
    self
  end

  #
  # The path of the uploaded file
  #
  # @return [String] The file path
  #
  def file_path
    fail "Layer has no file" unless shapefile.attached?

    file_path = nil
    with_layer_file { |layer_file| layer_file.open { |file| file_path = File.basename file.path } }
    file_path
  end

  #
  # Copy the uploaded file and returns the path on system. ActiveStorage make file difficult to get.
  #
  # @param [String] dst_folder The destination folder to copy the file to (optional) (default: Settings.shapefiles_folder)
  #
  # @return [String] The path of the file
  #
  def export_file! dst_folder = Settings.shapefiles_folder
    with_layer_file do |file|
      src_file = file.path
      filename = File.basename src_file
      dst_filename = filename
      case File.extname filename
        when ".zip"
          Zip::File.open src_file do |zip_file|
            zip_file.each do |entry|
              case File.extname entry.name
                when ".shp"
                  dst_filename = "#{File.basename src_file, ".zip"}.shp.zip"
                  break
                when ".geojson"
                  filename = src_file.replace filename, entry.name
                  dst_filename = entry.name
              end
            end
          end
      end
      dst_path = File.join dst_folder, dst_filename
      FileUtils.touch dst_path
      FileUtils.copy_file file.path, dst_path
      return dst_filename
    end
  end

  #
  # Full feature view table name
  #
  # @return [String] The full view table name
  #
  def view_name_with_schema
    return unless schema && view_name

    feature_class.table_name
    # "#{schema}.#{view_name}"
  end

  #
  # The feature view name
  #
  # @return [String] The view name
  #
  def view_name
    "layer_view_#{layers}"
  end

  #
  # Generates and saves the feature SQL view
  #
  # @return [nil] nil
  #
  def generate_sql_view!
    self.sql_view = calculate_sql_view
    # save_sql_view!
  end

  #
  # Find the layer projection.
  #
  # @param [Boolean] force If true, replace the projection even if it already exists
  #
  # @return [String] The projection
  #
  def find_projection force = false
    self.projection = detect_projection if force || projection.blank?
    Rails.logger.debug "Found projection #{projection} for layer #{name}"
    projection
  rescue Layer::EpsgNotFound
    msg = projection.present? ? "Inconnu : #{projection}" : "N'a pu être détecté automatiquement"
    errors.add :projection, msg
  rescue Errno::ENOENT
    errors.add :shapefile, "Fichier introuvable"
  end

  #
  # Import the uploaded file into PostgreSQL and Dependencies
  #
  # @return [nil] nil
  #
  def import_shapefile!
    # Reset flags
    @import_marked_as_forced = false
    @force_sync_jobs = false
    @marked_for_import = false

    Rails.logger.debug "#{self}: Importing shapefile..."
    LayerChannel.broadcast_to(self, {status: "prepare"})
    find_projection
    LayerChannel.broadcast_to(self, {status: "importing"})
    import_features!
    LayerChannel.broadcast_to(self, {status: "publishing"})
    publish_to_geoserver!
    LayerChannel.broadcast_to(self, {status: "complete"})
  end

  #
  # Import features into PostgreSQL
  #
  # @return [nil] nil
  #
  def import_features!
    if skip_importing_file
      Rails.logger.warn "[#{self}] Importation of features skipped"
      return
    end
    Rails.logger.debug "[#{self}] Importing features..."
    result = begin
               LayerManager.new(self).import!
             rescue StandardError
               self.encoding = "LATIN1"
               LayerManager.new(self).import!
             end
    Rails.logger.debug "[#{self}] Importation of features done"
    Rails.logger.debug result.inspect
    result
  end

  def wait_for_import_done timeout
    Timeout.timeout timeout do
      until import_progress == 100
        reload
        Rails.logger.info "#{name} #{import_progress}"
        sleep 2
      end
    end
  end

  #
  # Create or update the layer on Geoserver
  #
  # @return [nil] nil
  #
  def publish_to_geoserver!
    return Rails.logger.warn "Geoserver management inactive" if skip_geoserver_management

    # generate_sql_view!
    self.geoserver_query = generate_geoserver_query
    GeoserverService.new(self).generate_layer!
    # create_default_style! if layer_style.blank?
    # layer_style.save! if layer_style.present?
  end

  def ensure_geoserver_use_style!
    create_default_style! && reload if layer_style.blank?

    service = GeoserverService.new self

    fail NotFoundOnGeoserver, self unless service.layer_definition

    layer_style_name = service.layer_definition["defaultStyle"]["name"]
    service.set_layer_default_style if layer_style_name != layer_style.geoserver_style_name
  end

  #
  # Create or update the layer on Geoserver
  #
  # @return [nil] nil
  #
  def delete_from_geoserver!
    if skip_geoserver_management
      Rails.logger.warn "Geoserver management inactive"
      return
    end

    # generate_sql_view!
    self.geoserver_query = generate_geoserver_query
    GeoserverService.new(self).delete_layer!
  end

  #
  # Setup feature class with by adaptating PostgreSQL table to Projections needs
  #
  # @return [nil] nil
  #
  def setup_feature_class! options = {}
    default_timeout = 10.seconds
    table_name = feature_class.table_name
    GeoserverService.reset_cache unless :skip_geoserver_management
    Timeout.timeout(options[:timeout] || default_timeout) do
      fail PG::UndefinedTable, table_name unless feature_class.table_exists?

      conn = self.class.connection
      conn.execute(
        "ALTER TABLE #{table_name}
          ADD COLUMN IF NOT EXISTS layer_id int DEFAULT #{id},
          ADD COLUMN IF NOT EXISTS dys_at_value real
        "
      )

      feature_class.fix_column_names!
    rescue PG::UndefinedTable
      Rails.logger.error "[#{self}] Table #{table_name} does not exist"
      feature_class.reset_column_information
      sleep 3
      retry
    end
  end

  #
  # Drops the feature table
  #
  # @return [nil] nil
  #
  def drop_features!
    return if sql_table_with_schema.blank?
    return if original_layer.present? # Destroy feature from original layer only

    feature_class.drop_table!
  end

  #
  # Collecion name as used in the service "Dependencies"
  #
  # @return [String] The collection name
  #
  def feature_collection_name
    "#{layers}_features"
  end

  def generate_feature_class_name
    fail "Layer name is not set" if name.blank?

    "#{I18n.transliterate(name).gsub(/\W/, "_").camelize}Feature"
  end

  def import_feature_class_name
    return parent.feature_class_name if child?

    feature_class_name
  end

  # Name of the geoserver layer
  # @return [String] The geoserver layer name
  def layers_value
    fail "Layer name is not set" if name.blank?

    I18n.transliterate(name).gsub(/\W/, "_").downcase
  end

  # Returns the name of the geoserver layer view with the namespace
  # @return [String] The name of the view with the schema
  # @example
  #  geoserver_full_name
  # # => "topp:tasmania_roads"
  def geoserver_full_name
    "#{GeoserverService::WORKSPACE}:#{layers}"
  end

  # Returns true if the layer is a multiple point layer
  # @return [Boolean] True if the layer is a multiple point layer, false otherwise
  def multipoint?
    geometry_types.include? MULTIPOINT_GEOMETRY_TYPE
  end

  def tegola_map map = nil
    if child?
      return "#{workspace}#{map.nil? ? "" : ("-" + map)}-#{original_layer.sql_table.tr("_", "-").sub(
        "-features",
        "-children"
      )}"
    end
    return unless sql_table
    return "#{workspace}-#{sql_table.tr "_", "-"}" if layer_type == LayerType.scenario

    "#{workspace}#{map.nil? ? "" : ("-" + map)}-#{sql_table.tr "_", "-"}"
  end

  def level
    return reference_level if reference_level
    return if !feature_type || feature_type.split("_").length <= 1

    (feature_type.split("_")[1].to_f / 1000)
  end

  def risk
    feature_type.split("_")[1] if feature_type
  rescue StandardError
    ""
  end

  #
  # Occurs when the projection of the layer could not be found
  #
  class EpsgNotFound < RuntimeError; end
  class NotFoundOnGeoserver < RuntimeError; end

  private

  def set_default_geoserver
    self.skip_geoserver_management = true if Rails.application.config.disable_geoserver
  end

  # Deletes asynchronoulsy the shape file and drop the feature table
  # @return [nil] nil
  def delete_shapefile!
    return unless shapefile.present? || is_imported? || child?

    shapefile.purge_later
    feature_class.drop_table!
  end

  #
  # Creates the feature view on PostgreSQL
  #
  # @return [nil] nil
  #
  def save_sql_view!
    fail ArgumentError, "Missing view SQL" if sql_view.blank?

    transaction do
      self.class.connection.execute "DROP TABLE IF EXISTS #{view_name_with_schema};"
      self.class.connection.execute "CREATE VIEW #{view_name_with_schema} AS #{sql_view}"
    end
  end

  #
  # Add the layer to the default map
  #
  # @return [[Layer]] The map layers
  #
  def add_to_map
    return true unless organisation.maps.count == 1 && !organisation.maps.first.layers.include?(self)

    organisation.maps.first.layers << self
  end

  def update_tegola
    LayerManager.refresh_tegola self
  end

  #
  # Mark the layer as to be imported into Geoserver
  #
  # @return [[Boolean]] true
  #
  def mark_for_import!
    self.marked_for_import = true
    self.is_imported = true
  end

  #
  # Return true if the layer is marked as to be imported into the Geoserver
  #
  # @return [[Boolean]] True if marked, false otherwise
  #
  def marked_for_import?
    !marked_for_import.nil?
  end

  def mark_importable!
    @import_marked_as_forced = true
  end

  #
  # Import file into PostgreSQL table. This method create a background job
  # unless `force_sync_jobs` is set to `true`.
  #
  # @return [nil] nil
  #
  def import_file!
    @importable = false
    Rails.logger.debug "Shapefile #{shapefile}"
    # unless marked_for_import?
    #   Rails.logger.warn "Layer #{self} is not marked to be imported"
    #   return true
    # end\

    if force_sync_jobs
      LayerImporter.perform_now self
    else
      LayerImporter.perform_later self
    end
  end

  #
  # Remove layer from Geoserver
  #
  # @return [nil] nil
  #
  def delete_geoserver_layer!
    if skip_geoserver_management
      Rails.logger.warn "Geoserver management inactive"
      return
    end
    DeleteLayerJob.perform_now self
  end

  def purge_threats!
    implied_threats.delete_all
  end

  #
  # Sets default values for the layer when the layer data is imported
  #
  # @return [nil] nil
  #
  def set_default_values_for_import
    self.feature_class_name ||= generate_feature_class_name
    self.layer_source ||= LayerSource.import_default
    self.source_url = "/tegola/maps/" + workspace + "/" + layers_value + "/{z}/{x}/{y}.pbf" # "/geoserver/#{workspace}/wms"
    self.layers ||= layers_value
    self.sql_table ||= feature_collection_name
    self.feature_type ||= self.sql_table
  end

  def set_default_values_for_scenario
    self.name ||= "#{reference_level}m à #{reference.label}" if reference && reference_level
    self.name ||= "#{forecastable_model.name} #{reference.label}" if reference && forecastable_model
    self.reference_level ||= reference.id
    self.groupped_in ||= reference.label if reference && reference_type != "AlertThreshold"
  end

  #
  # Sets default values for the layer
  #
  # @return [nil] nil
  #
  def set_default_values
    self.workspace ||= organisation.workspace
    self.schema ||= organisation.workspace
    set_default_values_for_import if is_imported?
    set_default_values_for_scenario if scenario?
    self.layer_source ||= LayerSource.child_default if original_layer_id.present?
    self.icon_name = "question-circle" unless icon.attached? || icon_settable?
    self.layers = layers_value if layers.blank?
    self.layer_type = LayerType.default if layer_type.blank?
    self.paint = {} if paint.blank?
    true
  end

  def set_feature_class_name
    self.feature_class_name = generate_feature_class_name if is_imported? || child?
  end

  def sanitize_group_options
    return if group_options.blank?

    self.group_options = group_options.filter(&:present?) # .map(&:strip)
  end

  def group_options_valid # rubocop:disable Metrics/AbcSize, Metrics/CyclomaticComplexity
    return if group_options.blank? || !group_options_changed?

    errors.add :group_options, "must be an array" unless group_options.is_a? Array
    errors.add :group_options, "must be an array of strings" unless group_options.all? String

    errors.add :group_options, "must be an array of strings with exactly two elements" if group_options.count != 2

    return unless group_options.any? { |opt| !feature_attribute_names.include?(opt) }

    errors.add :group_options, "must contains existing feature attributes"
  end

  def paint_valid
    # TODO : validate custom painting
    true
    #   Rails.logger.info str_paint
    #   self.paint = ActiveSupport::JSON.decode str_paint
    # rescue ActiveSupport::JSON.parse_error
    #   errors.add :paint, "#{str_paint} invalid JSON"
  end

  def mark_as_updated_if_icon_changes
    self.updated_at = Time.now.utc if icon_settable?
  end

  def create_child_indexes
    return unless parent_filter

    feature_table = original_layer.sql_table_with_schema
    feature_attribute = parent_filter.strip.split(/[\s=]+/)[0]
    return if original_layer.features.attribute_names.exclude? feature_attribute

    layer_index_name = "idx_#{original_layer.sql_table.slice 0, 15}_#{feature_attribute}"
    Rails.logger.debug "Creating index #{layer_index_name} on #{feature_table} (#{feature_attribute})"
    self.class.connection.add_index feature_table, feature_attribute, name: layer_index_name, if_not_exists: true
  end

  class ExportFormatNotSupported < StandardError; end
end
