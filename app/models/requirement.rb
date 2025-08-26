# frozen_string_literal: true
# == Schema Information
#
# Table name: requirements
#
#  id                           :integer          not null, primary key
#  feature_dependency_config_id :integer          not null
#  feature_attribute            :string           not null
#  feature_result               :string           not null
#  comparator                   :string           not null
#  created_at                   :datetime         not null
#  updated_at                   :datetime         not null
#  dependency_variable_id       :integer
#  compared_value               :string
#  dependency_type              :string
#  dependency_id                :integer
#
# Indexes
#
#  index_requirements_on_dependency_type_and_dependency_id  (dependency_type,dependency_id)
#  index_requirements_on_dependency_variable_id             (dependency_variable_id)
#  index_requirements_on_feature_dependency_config_id       (feature_dependency_config_id)
#

##
# Represents a condition in order a group of features to be functional
class Requirement < ApplicationRecord
  # @return [Hash] Available comparators between feature value and dependency value
  COMPARATOR_KEYS = {eq: "==", lt: "<", lte: "<=", gt: ">", gte: ">="}.freeze
  # @return [Array<String>] Available comparators between feature value and dependency value
  COMPARATORS = COMPARATOR_KEYS.keys.map(&:to_s).freeze

  # @return [String] Default comparator
  DEFAULT_COMPARATOR = COMPARATORS[1]

  # @return [String] Default feature result
  DEFAULT_FEATURE_RESULT = "isFunctional"

  # @!attribute [rw] comparator_value
  serialize :compared_value, coder: JSON

  belongs_to :feature_dependency_config
  belongs_to :dependency_variable, class_name: "FeatureVariable"
  belongs_to :dependency, polymorphic: true
  validates :feature_attribute,
            presence: true,
            uniqueness: {scope: %i[dependency_variable_id feature_dependency_config]},
            unless: :skip_feature_attribute # -> { dependency_variable.try(:boolean?) }
  validates :comparator, presence: true, inclusion: {in: COMPARATORS}
  validates :dependency_variable_id,
            presence: true,
            uniqueness: {scope: %i[feature_attribute feature_dependency_config]}
  validates :dependency_type, presence: true
  validates :dependency_id, presence: true

  after_initialize :default_values
  before_validation :ensure_dependency_variable_exists!, :set_comparator, :set_compared_value!
  after_validation :check_if_valid

  validate :validate_attributes_comparable

  delegate :layer, to: :feature_dependency_config
  #  delegate :dependency, to: :feature_dependency_config

  def check_if_valid
    Rails.logger.info errors.full_messages
    true
  end

  private

  #
  # Validates that the compared variable exists. If not, creates it. Dependency variable must exist in order to find out if feature is functional or not
  #
  # @return [FeatureVariable] The variable
  #
  def ensure_dependency_variable_exists!
    new_variable = attributes_before_type_cast["dependency_variable_id"]
    return if /^\d*$/.match?(new_variable.to_s)

    self.dependency_variable = FeatureVariable.find_or_create_by!(
      layer_id: feature_dependency_config.dependency_id,
      name: new_variable
    )
  end

  #
  # Sets default values
  #
  # @return [nil] nil
  #
  def default_values
    self.comparator ||= DEFAULT_COMPARATOR
    self.feature_result ||= DEFAULT_FEATURE_RESULT
  end

  def set_compared_value!
    self.compared_value ||= true if dependency_variable.try :boolean?
    true
  end

  def set_comparator
    self.comparator = "eq" if dependency_variable.try :boolean?
    true
  end

  def skip_feature_attribute
    dependency_variable.try :boolean?
  end

  def validate_attributes_comparable
    return unless dependency_variable && feature_attribute

    feature_attribute_type = feature_dependency_config.feature_attribute_type(feature_attribute).to_s
    dependency_attribute_type = dependency_variable.variable_type.to_s

    [
      ["string"],
      %w[integer decimal float number],
      ["boolean"]
    ].each do |types|
      return true if types.include?(feature_attribute_type) && types.include?(dependency_attribute_type)
    end

    errors.add :feature_attribute,
               :not_comparable,
               type: dependency_attribute_type,
               expected_type: feature_attribute_type
  end
end
