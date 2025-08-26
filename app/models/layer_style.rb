# frozen_string_literal: true

# == Schema Information
#
# Table name: layer_styles
#
#  id              :bigint           not null, primary key
#  icons           :jsonb
#  rules           :jsonb
#  used_attributes :jsonb
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  layer_id        :bigint           not null
#
# Indexes
#
#  index_layer_styles_on_layer_id  (layer_id)
#
# Foreign Keys
#
#  fk_rails_...  (layer_id => layers.id)
#
require "color"
require "rexml/document"
require "svg_icon"
require "svg_icon/generator"
class LayerStyle < ApplicationRecord
  # Keyword used to identify the time based color rule
  TIME_BASED_COLOR = "TIME_BASED_COLOR"
  SLD_SIZE_PATTERN = /^\d+(|:m|ft|px)$/i
  HTML_COLOR_PATTERN = /\A#([A-Fa-f0-9]{6}|[A-Fa-f0-9]{3})\z/
  RGB_COLOR_PATTERN = /^rgb\(\d{1,3},\d{1,3},\d{1,3}\)$/i

  # JSON schema path for the style rules
  STYLE_RULES_SCHEMA_PATH = Rails.root.join("app/schemas/layer_style_rules.json").freeze
  # JSON schema for the style rules
  STYLE_RULES_SCHEMA = File.read(STYLE_RULES_SCHEMA_PATH).freeze

  # Starting color for the timeline legend gradient
  LEGEND_START_COLOR = Color::RGB.new 150, 33, 40
  # Second color for the timeline legend gradient
  LEGEND_SECOND_COLOR = Color::RGB.new 255, 152, 0
  # Ending color for the timeline legend gradient
  LEGEND_END_COLOR = Color::RGB.new 255, 246, 163
  # Array of colors for the timeline legend gradient
  GRADIENT_COLORS = [LEGEND_START_COLOR, LEGEND_SECOND_COLOR, LEGEND_END_COLOR].freeze

  # Color for the static legend icon
  LEGEND_STATIC_COLOR = Color::RGB.new(250, 0, 250).html
  # Color for the provider legend icon
  LEGEND_PROVIDER_COLOR = Color::RGB.new(0, 0, 250).html
  # Color for the functionnal legend icon
  LEGEND_FUNCTIONNAL_COLOR = Color::RGB.new(0, 250, 0).html
  # Keyword used to identify the functional icon
  FUNCTIONAL_ICON_SUFFIX = "functional"

  SCALE_POINTS = [
    0,
    200,
    500,
    700,
    1000,
    3000,
    5000,
    10_000,
    12_000,
    15_000,
    17_000,
    20_000,
    25_000,
    30_000,
    40_000,
    50_000,
    75_000,
    100_000,
    300_000
  ].freeze

  # Returns the scale denominators
  # @return [Hash] the scale denominators
  # @see #scale_denominators
  SCALE_DENOMINATORS = SCALE_POINTS.each_with_object({}) do |point, res|
    res[point] = (68.3652 - ((point**0.180648) * 6.24298)) * Settings.map_icons_magnification.to_f
    res.delete point if res[point].negative?
    res
  end

  attr_accessor :prevent_cache_update, # Used to prevent cache update when creating a layer style
                :skip_geoserver_management # Used to skip geoserver management when creating a layer style

  after_initialize :set_test_mode, if: -> { Rails.env.test? }
  after_initialize :set_default_geoserver

  belongs_to :layer
  # validates :rules, json: {message: -> errors { errors }, schema: STYLE_RULES_SCHEMA}
  validates :layer, presence: true, uniqueness: true
  validate :rule_icons_must_exist, :property_name_is_sql_compatible

  before_validation :set_used_attributes
  after_save_commit :publish_to_geoserver!

  has_many :rules,
           lambda {
             order "name ASC"
           },
           class_name: "LayerStyleRule",
           dependent: :destroy,
           inverse_of: :layer_style
  accepts_nested_attributes_for :rules, allow_destroy: true

  # attr_accessor :skip_geoserver_management

  # Returns the color for a given period
  # @param [TimeInterval] period
  # @return [String] the HTML color
  def self.period_color period
    from = period.from
    return LEGEND_FUNCTIONNAL_COLOR if Integer(from).negative?

    color_index = ForecastableModel.uniq_periods.index { |uniq_period| uniq_period.from.to_s == from.to_s }
    ForecastableModel.intervals_with_colors[color_index].color
  end

  # Returns the color gradient for the given min and max values
  # @param [Integer] min
  # @param [Integer] max
  # @return [Color::Gradient] the color gradient
  def self.color_gradient min, max
    Gradient::Gradient.new min, max, GRADIENT_COLORS
  end

  # Validates the JSON Schema of the rules
  # @raise [RuntimeError] if the rules are not valid
  # @return [Boolean] true if the rules are valid
  # @see https://json-schema.org/
  def validate_rules new_rules = nil
    JSON::Validator.fully_validate(STYLE_RULES_SCHEMA, new_rules || rules)
  end

  # Generate the SLD for the current layer style
  # @return [String] the SLD
  def to_sld
    ApplicationController.renderer.render "geoserver_styles/index", layout: false, locals: {style: self}
  end

  # Returns the uniq forecast periods.
  # Periods are cached.
  # @return [Array<TimeInterval>] the uniq forecast periods
  def periods
    @periods ||= ForecastableModel.uniq_periods
  end

  # Returns the periods with their associated color
  # @return [Hash] the periods with their associated color
  def periods_with_color
    period_colors = {}
    periods.map { |period| period_colors[period] = period_color period }
    period_colors
  end

  # Return icon path if the icon exists, nil otherwise
  # @param [Hash] rule
  # @param [TimeInterval] period
  # @return [String] the icon path
  def icon_if_exist rule, period = nil
    icon_path = icon_path_for rule, period
    return icon_path if File.exist? icon_path

    Rails.logger.error "Icon #{icon_name_for rule, period} does not exist"
    nil
  end

  # Generates icons for the current layer style
  # @return [Array<String>] paths to the generated icons
  # @raise [RuntimeError] if the icons are not valid
  def generate_icons!
    Rails.logger.debug "Generating icons for layer #{layer.name}"
    SvgIcon::Generator.new(self).generate!
  end

  # Returns the colors for the legend
  # @return [Hash] the colors for the legend
  # @example
  #  {
  #    "ASS: 0m à 0.5m"=>{"fill"=>"#c6dbbc"},
  #    "ASS: 0.5m à 1m"=>{"fill"=>"#b1c7a7"},
  #    # ...
  #  }
  def legend_colors
    legend = {}
    rules.each do |rule|
      next unless rule["filters"]

      rule["filters"].each { |filter| legend[filter["propertyValue"]] = filter["color"] }
    end
    legend
  end

  # Returns the color for a given period
  # @param [TimeInterval] period
  # @return [Color::RGB] the color
  def period_color period
    self.class.period_color period
  end

  # Returns the color gradient for the current layer style
  # @return [Color::Gradient] the color gradient
  def color_gradient
    self.class.color_gradient 0, ForecastableModel.uniq_periods.count - 1
  end

  # Returns the SQL columns needed to apply the current layer style
  # @return [Array<String>] the SQL columns
  def sql_query_attributes
    return [] if rules.blank?

    query_attributes = []

    rules.map { |rule| query_attributes += rule.sql_query_attributes }
    query_attributes.flatten.compact.uniq
  end

  def sld_raw_value? value
    case value.to_s
      when "true", "false", "none", TIME_BASED_COLOR, SLD_SIZE_PATTERN, HTML_COLOR_PATTERN, RGB_COLOR_PATTERN, /^[\d.]+$/
        true
      else
        false
    end
  end

  # Returns an Array of the attributes used by this style's rules, with their type
  # @return [Array<Hash>] the attributes with their type
  # @example
  #  [{name: 'name', type: 'varchar'}, {name: 'age', type: 'number'}]
  # @note The type is used to generate the SQL query
  # @see #sql_query_attributes
  # @see #sql_column_type
  def used_attributes_with_type
    attributes_with_types = {}
    attr_types = rules.map(&:used_attributes_with_type).flatten.uniq.compact
    attr_types.each_with_object attributes_with_types do |attribute, attributes|
      next if attribute.nil? || [attribute[:name], attribute[:type]].any?(&:blank?)

      attributes[attribute[:name]] = attribute[:type] unless attributes[attribute[:name]]
    end
    attributes_with_types
  end

  # Send the layer style to Geoserver
  # @return [Boolean] true if the style was successfully sent
  def publish_to_geoserver!
    return if skip_geoserver_management

    generate_icons!
    geoserver_style_exists? ? update_geoserver_style : create_geoserver_style
    layer.ensure_geoserver_use_style!
    layer.publish_to_geoserver! # Force layer update
  end

  # Geoserver layer style name
  # @return [String] the style name
  def geoserver_style_name
    layer.layers.to_s
  end

  def obsolete?
    layer.multipoint? && layer.icon.created_at > updated_at
  end

  private

  def set_default_geoserver
    self.skip_geoserver_management = true if Rails.application.config.disable_geoserver
  end

  # Sets the attributes used by this style's rules
  # @return [Array<String>] the attributes
  def set_used_attributes
    return [] if rules.blank?

    attributes = []
    rules.map do |rule|
      attributes << rule.time_field["propertyName"].downcase if rule.time_field.present?

      rule.style&.each_value do |attribute_value|
        placeholders = attribute_value.to_s.scan(/(?:%([^%]+)%([^%]*))/)
        next if placeholders.empty?

        attributes += placeholders.map(&:first)
      end

      next if rule["filters"].blank?

      attributes += rule["filters"]
                    .filter { |filter| filter["propertyName"].present? }
                    .map { |filter| filter["propertyName"].downcase }
    end
    self.used_attributes = attributes.flatten.compact.uniq
  end

  # Updates the layer style on geoserver
  # @return [Boolean] true if the update was successful
  def update_layer_style_cache!
    layer.save_sld_style!
  end

  # Geoserver layer style definition
  # @return [Hash] the style definition
  def geoserver_style_definition
    {
      style: {
        name: geoserver_style_name.to_s,
        filename: "#{geoserver_style_name}.sld"
      }
    }
  end

  # Checks if the style exists on Geoverver
  # @return [Boolean] true if the style exists
  def geoserver_style_exists?
    return false if skip_geoserver_management

    result = RestClient.get GeoserverService::STYLE_PATH
    styles = JSON.parse(result.body)["styles"]["style"]
    styles&.any? { |style| style["name"] == geoserver_style_name }
  end

  # Creates the style on Geoserver
  # @return [Boolean] true if the style was successfully created
  def create_geoserver_style
    return false if skip_geoserver_management

    RestClient.post(
      GeoserverService::STYLE_PATH,
      geoserver_style_definition.to_json,
      content_type: "application/json"
    )
    upload_sld
  end

  # Updates the style on Geoserver
  # @return [Boolean] true if the style was successfully created
  def update_geoserver_style
    return false if skip_geoserver_management

    RestClient.put(
      "#{GeoserverService::STYLE_PATH}/#{geoserver_style_name}",
      geoserver_style_definition.to_json,
      content_type: "application/json"
    )
    upload_sld
  end

  # Uploads the SLD file to Geoserver
  # @return [Boolean] true if the SLD file was successfully uploaded
  # @see #sld_file
  def upload_sld
    return false if skip_geoserver_management

    RestClient.put(
      "#{GeoserverService::STYLE_PATH}/#{geoserver_style_name}.sld",
      to_sld,
      content_type: "application/vnd.ogc.sld+xml"
    )
    GeoserverService.reset_cache
    true
  rescue RestClient::BadRequest => error
    Rails.logger.error error.response
  end

  # Update the style's layer on geoserver
  # @return [Boolean] true if the update was successful
  def update_layer_cache!
    layer.publish_to_geoserver!
  end

  # Validate that an icon exist for each rule
  # @return [Boolean] true if the validation was successful
  def rule_icons_must_exist
    return true if rules.blank?

    is_valid = true

    rules.each do |rule|
      icon_name = rule["icon"]
      next unless icon_name

      is_valid = false
      next unless icons.none? { |icon| icon["name"] == icon_name }

      errors.add :rules, "Icon for rule #{rule["name"].inspect} is missing"
    end
    is_valid
  end

  def set_test_mode
    Rails.logger.warn "LayerStyle is in test mode (skip Geoserver)" if Rails.env.test?
    self.skip_geoserver_management = true
  end

  # Validates that the rule property names can be a valid SQL column name
  # @return [Boolean] true if the validation was successful
  def property_name_is_sql_compatible
    return true if rules.blank?

    is_valid = true

    rules.each do |rule|
      next if rule.filters.blank?

      is_valid = is_valid && validate_rule_property_name(rule) && validate_time_field_property_name(rule)
    end
  end

  # Validates that the rule property names can be a valid SQL column name
  # @return [Boolean] true if the validation was successful
  # @see #property_name_is_sql_compatible
  def validate_rule_property_name rule
    is_valid = true
    rule.filters.each do |filter|
      next if /\A[a-z0-9_]+\Z/.match?(filter["propertyName"])

      is_valid = false
      errors.add :rules, "Invalid property name: #{filter["propertyName"].inspect}"
    end
    is_valid
  end

  # Validates that the rule time field property name can be a valid SQL column name
  # @return [Boolean] true if the validation was successful
  def validate_time_field_property_name rule
    is_valid = true
    time_field = rule.time_field
    unless time_field.blank? || time_field["propertyName"] =~ /\A[a-z0-9_]+\Z/
      is_valid = false
      errors.add :rules, "Invalid time field property name: #{time_field["propertyName"].inspect}"
    end
    is_valid
  end
end
