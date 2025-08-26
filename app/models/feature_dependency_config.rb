# frozen_string_literal: true
# == Schema Information
#
# Table name: feature_dependency_configs
#
#  id                   :integer          not null, primary key
#  layer_id             :integer          not null
#  dependency_id        :integer          not null
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  feature_attribute    :string
#  dependency_attribute :string
#
# Indexes
#
#  index_feature_dependency_configs_on_dependency_id  (dependency_id)
#  index_feature_dependency_configs_on_layer_id       (layer_id)
#

##
# Represents a dependency configuration of a feature type's attribute towards another feature type's attribute.
# For example :
#   a Road may depends on a Gauging station based on the Road's attribute value of `station_name`
#   versus Gaugung Station attribute value of `name`
#
#   This configuration will be represented by a FeatureDependencyConfig with:
#   FeatureDependencyConfig.new(
#     layer: Road,
#     dependency: GaugingStation,
#     feature_attribute: 'station_name',
#     dependency_attribute: 'name'
#   )
#
#   This configuration would have many requirements that would be used to determine if a Road is functional or not.
class FeatureDependencyConfig < ApplicationRecord
  belongs_to :layer
  belongs_to :dependency, class_name: "Layer"
  has_many :requirements, dependent: :destroy

  validates :layer_id, presence: true, uniqueness: {scope: [:dependency_id]}
  validates :dependency_id, presence: true, uniqueness: {scope: [:layer_id]}
  # validates_associated :layer, :dependency
  validate :attributes_must_exist
  validate :validate_attributes_comparable

  attr_accessor :ignore_graph_db # For tests only

  after_save :apply!, unless: :ignore_graph_db, if: proc { Settings.v2 }
  after_update :update_indexes!, if: proc { Settings.v1 }
  after_create :create_indexes!, if: proc { Settings.v1 }
  before_destroy :drop_indexes!, if: proc { Settings.v1 }
  before_destroy :unapply!, unless: :ignore_graph_db, if: proc { Settings.v2 }

  accepts_nested_attributes_for :requirements, allow_destroy: true

  # Get all potential dependency features
  # @return [ActiveRecord::Relation]
  def dependency_features
    dependency.feature_class.all
  end

  # Get all dependent features
  # @return [ActiveRecord::Relation]
  # @example
  # gauging_station = GaugingStation.first
  # gauging_station.dependent_features
  # => #<ActiveRecord::Relation [#<Road id: 1, name: "Road 1", ...>]>
  def dependent_features dependency_feature = nil
    return layer.feature_class.all unless dependency_feature

    layer.features
         .joins("INNER JOIN #{dependency.sql_table_with_schema}
                  ON #{layer.sql_table_with_schema}.#{feature_attribute} = #{dependency.sql_table_with_schema}.#{dependency_attribute}")
         .where([
           "%s = %s",
           "#{dependency.sql_table_with_schema}.#{dependency_attribute}",
           dependency_feature.public_send(dependency_attribute.to_sym).to_s
         ])
  end

  # Get all feature dependencies for a given dependent feature
  # @param dependent_feature [FeatureClass]
  # @return [ActiveRecord::Relation]
  # @example
  #  road = Road.first
  #  road.dependencies
  #  => #<ActiveRecord::Relation [#<GaugingStation id: 1, name: "Gauging Station 1", ...>]>
  def dependencies dependent_feature
    fail ArgumentError, "Dependent feature can't be blank" if dependent_feature.blank?

    unless dependent_feature.is_a? dependency.feature_class
      fail ArgumentError, "Dependent feature must be a #{dependency.feature_class}"
    end

    validate!

    cache_key = "#{dependent_feature.id}_#{id}_#{updated_at.to_i}_dependencies"
    Rails.cache.fetch cache_key, cache_nil: true do
      Rails.logger.debug "Cache miss for #{cache_key} - #{layer}"
      feature_lookup_attribute = "#{layer.sql_table}.#{dependency_attribute}"
      conditions = {}
      conditions[feature_lookup_attribute] = dependent_feature.public_send(feature_attribute.to_sym).to_s
      Rails.logger.debug "Conditions: #{conditions}"

      layer.features
           .joins("INNER JOIN #{dependency.sql_table_with_schema}
                    ON #{layer.sql_table_with_schema}.#{feature_attribute} = #{dependency.sql_table_with_schema}.#{dependency_attribute}")
           .where(conditions).all
    end
  end

  # Human readable identifier
  def to_s
    "#{layer} -> #{dependency}"
  end

  # Create indexes on the feature table on its dependency
  def create_indexes!
    Rails.logger.debug "Creating indexes for FeatureDependencyConfig #{id}"
    create_dependency_variable_index!
    create_feature_index!
  end

  # Updates indexes on the feature table on its dependency
  def update_indexes!
    Rails.logger.debug "Updating indexes for FeatureDependencyConfig #{id}"
    if dependency_id_previously_changed? || dependency_attribute_previously_changed?
      drop_dependency_variable_index!
      create_dependency_variable_index!
    end
    return unless layer_id_previously_changed? || feature_attribute_previously_changed?

    drop_feature_index!
    create_feature_index!
  end

  # Drop indexes on the feature table on its dependency
  def drop_indexes!
    Rails.logger.debug "Dropping indexes for FeatureDependencyConfig #{id}"
    drop_feature_index!
    drop_dependency_variable_index!
  end

  # Drop index on the feature table
  def drop_feature_index!
    return unless layer

    Rails.logger.debug "Dropping index #{layer_index_name}"
    self.class.connection.remove_index layer.feature_class.table_name, name: layer_index_name, if_exists: true
  end

  # Drop index on the dependency table
  def drop_dependency_variable_index!
    return unless dependency

    Rails.logger.debug "Dropping index #{dependency_index_name}"
    self.class.connection.remove_index dependency.feature_class.table_name,
                                       name: dependency_index_name,
                                       if_exists: true
  end

  # Gest the feature's table index name
  def layer_index_name
    "idx_req_#{feature_attribute.gsub(/\W/, "")}_#{id}_feat"
  end

  # Gest the dependency's table index name
  def dependency_index_name
    "idx_req_#{dependency_attribute.gsub(/\W/, "")}_#{id}_dep"
  end

  # Create index on the dependency table
  def create_dependency_variable_index!
    dependency_variable_table = dependency.feature_class.table_name
    Rails.logger.debug "Creating index #{dependency_index_name} on #{dependency_variable_table} (#{dependency_attribute})"
    self.class.connection.add_index(
      dependency_variable_table,
      dependency_attribute,
      name: dependency_index_name,
      if_not_exists: true
    )
  end

  # Create index on the feature table
  def create_feature_index!
    feature_table = layer.feature_class.table_name
    Rails.logger.debug "Creating index #{layer_index_name} on #{feature_table} (#{feature_attribute})"
    self.class.connection.add_index feature_table, feature_attribute, name: layer_index_name, if_not_exists: true
  end

  def feature_attribute_type attribute = feature_attribute
    column = layer.feature_class.column_for_attribute attribute

    if column.is_a? ActiveRecord::ConnectionAdapters::NullColumn
      Rails.logger.error "Attribute #{attribute} does not exist on #{layer.feature_class}"
      Rails.logger.error "Attributes are #{layer.feature_class.column_names}"
      fail "Attribute #{attribute} does not exist on #{layer.feature_class}"
    end

    column.type
  end

  def dependency_attribute_type attribute = dependency_attribute
    column = dependency.feature_class.column_for_attribute attribute

    if column.is_a? ActiveRecord::ConnectionAdapters::NullColumn
      Rails.logger.error "Attribute #{attribute} does not exist on #{dependency.feature_class}"
      Rails.logger.error "Attributes are #{dependency.feature_class.column_names}"
      fail "Attribute #{attribute} does not exist on #{dependency.feature_class}"
    end

    column.type
  end

  private

  # Validates that layer and dependency classes both exist
  def features_must_exist
    errors.add :layer_id, "Layer must exist" if layer.nil?
    return unless dependency.nil?

    errors.add :dependency_id, "Dependency must exist"
  end

  # Validates that the attributes of both layer and dependency exist.
  def attributes_must_exist
    # Missing features classes already handled
    return if errors.any? && [layer, dependency].any?(&:nil?)

    if layer.feature_class.column_names.exclude? feature_attribute
      errors.add :feature_attribute,
                 "Attribute #{feature_attribute} does not exist on #{layer.feature_class}. Attributes are #{layer.feature_class.column_names}"
    end
    return if dependency.feature_class.column_names.include? dependency_attribute

    errors.add :dependency_attribute,
               "Attribute #{dependency_attribute} does not exist on #{dependency.feature_class}. Attributes are #{dependency.feature_class.column_names}"
  end

  def validate_attributes_comparable
    return unless errors.empty?

    [
      ["string"],
      %w[integer decimal float number],
      ["boolean"]
    ].each do |types|
      if types.include?(feature_attribute_type.to_s) &&
         types.include?(dependency_attribute_type.to_s)

        return true
      end
    end

    errors.add :feature_attribute,
               :not_comparable,
               type: feature_attribute_type,
               expected_type: dependency_attribute_type
  end
end
