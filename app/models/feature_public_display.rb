# frozen_string_literal: true

# == Schema Information
#
# Table name: feature_public_displays
#
#  id             :bigint           not null, primary key
#  attribute_name :string           not null
#  column_name    :jsonb            not null
#  feature_type   :string
#  include_path   :jsonb            not null
#  layer_type     :string           not null
#  null_value     :string
#  position       :integer          not null
#  public_name    :string           not null
#  searchable     :boolean
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  layer_id       :bigint           not null
#
# Indexes
#
#  index_feature_public_displays_on_layer_type_and_layer_id  (layer_type,layer_id)
#
class FeaturePublicDisplay < ApplicationRecord
  default_scope { order layer_id: :asc, position: :asc }
  belongs_to :layer, polymorphic: true, touch: true, inverse_of: :feature_public_displays
  before_validation :set_default_position, on: :create
  validates :attribute_name, uniqueness: {scope: %i[layer_type layer_id]}
  validates :column_name, uniqueness: {scope: %i[layer_type layer_id]}
  validates :position, uniqueness: {scope: %i[layer_type layer_id]}
  validates :attribute_name, :column_name, :position, :layer_type, :layer_id, :public_name, presence: true
  validate :column_name_must_be_array_or_string
  after_save :refresh_provider

  attr_accessor :suspend_tegola_update

  # class << self
  #   private :format_result, :add_query_join
  # end

  # Returns all the public values of the given feature, ordered by their `position`
  # @param feature [Feature] the feature to get the public values from
  # @param estimator [ForecastBulletin] the estimator to get the public values from
  # @param layerable [Layer|LayerAggregation] the layerable to get the public values from
  # @return [Array<Hash>] the public values of the given feature
  # @example
  # fpd = FeaturePublicDisplay.new(column_name: 'd', attribute_name: 'bar', position: 1)
  # fpd = FeaturePublicDisplay.new(column_name: 'a.b.c', attribute_name: 'foo', position: 2)
  # FeaturePublicDisplay.public_values(feature) #=> [{ foo: 'FOO value' }, { bar: 'BAR value' }]
  # @see #public_value
  def self.public_values feature, estimator, layerable = nil
    layerable ||= feature.layer
    return [] if layerable.feature_public_displays.blank?

    query = feature.class

    partial_query = query.select(layerable.feature_public_displays.map(&:sql_select))

    if layerable.dynamic?
      partial_query = partial_query.joins(:feature_results)
                                   .left_joins(feature_results: :override)
                                   .where(feature_results: {estimated_by: estimator})
    end
    result = partial_query.find(feature.id).attributes
    format_result layerable, result
  end

  # Returns the result of the query, formatted as a Hash
  # @param feature [Feature] the feature concerned by the query
  # @param result [Hash] the result of the query
  # @return [Array<Hash>] the formatted result
  def self.format_result layerable, result
    layerable.feature_public_displays.map do |display|
      {
        name: display.public_name,
        value: result[display.attribute_name.downcase],
        order: display.position
      }
    end
  end

  # Adds the `JOIN` clause to the query
  # @param query [ActiveRecord::Relation] the query to add the `JOIN` clause to
  # @param feature [Feature] the feature concerned by the query
  # @return [ActiveRecord::Relation] the query with the `JOIN` clause(s) added
  def self.add_query_join query, layerable
    included_paths = layerable.feature_public_displays.filter_map(&:include_path).uniq.map do |path|
      path.flatten.map(&:to_sym)
    end.flatten.uniq
    return query.left_outer_joins included_paths if included_paths.present?

    query
  end

  # Returns the public value of the given feature
  # @param feature [Feature] the feature to get the public value from
  # @return [Hash] the public value of the given feature
  # @example
  # fpd = FeaturePublicDisplay.new(column_name: 'd', attribute_name: 'foo', position: 1)
  # fdp.public_value(feature) #=> { foo: 'FOO value' }
  def public_value feature, estimator, layerable = nil
    layerable ||= feature.layer
    self.class.public_values(feature, estimator, layerable).find { |value| value[:name] == public_name }
  end

  # Returns the `SELECT` clause for the column_name
  # @return [String] the `SELECT` clause for the column_name
  # @example
  #  fpd = FeaturePublicDisplay.new(column_name: 'a.b.c', attribute_name: 'foo')
  #  sql_select #=> "a.b.c AS bar"
  def sql_select
    case column_name.class.to_s
      when "Array"
        "#{column_name.join "."} AS #{attribute_name}"
      when "String"
        "#{FeatureResultOverride.override_select_query_part column_name} AS #{attribute_name}"
      else
        Rails.logger.error "Invalid column_name type: #{column_name.class}"
        fail "column_name must be a Array or String, got #{column_name.class}"
    end
  end

  private

  # Validates that the column_name is either a String or an Array
  # @return [void]
  def column_name_must_be_array_or_string
    return if column_name.instance_of?(::Array) || column_name.instance_of?(::String)

    Rails.logger.error "Invalid column_name type: #{column_name.class}"
    errors.add :column_name, "column_name must be a Array or String"
  end

  def set_default_position
    self.position = layer.feature_public_displays.count + 1
  end

  def refresh_provider
    return if suspend_tegola_update

    Rails.logger.debug "Refresh tegola provider for columns of #{layer}"
    LayerManager.refresh_tegola layer
  end
end
