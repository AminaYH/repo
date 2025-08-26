# frozen_string_literal: true

# == Schema Information
#
# Table name: feature_attributes
#
#  id             :bigint           not null, primary key
#  attribute_name :string
#  is_identifier  :boolean          default(FALSE), not null
#  is_visible     :boolean
#  java_type      :string           default("java.lang.String")
#  name           :string
#  order          :integer
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#

##
# Represents a visible (aka public) feature attribute.
# Make a feature attribute visible in the UI with a human name (`name`) in a given `order`.
#
class FeatureAttribute < ApplicationRecord
  VALID_TYPES = %w[String Integer].freeze
  belongs_to :feature_display, inverse_of: :feature_attributes, touch: true
  validates :attribute_name, uniqueness: {scope: [:feature_display]}
  validates :name, uniqueness: {scope: [:feature_display], if: :is_visible}
  validates :order, uniqueness: {scope: [:feature_display], if: :is_visible}
  validates :is_identifier, uniqueness: {scope: [:feature_display], if: :is_identifier}
  validates :attribute_name, :name, :order, :feature_display, presence: true
  validate :attribute_must_exist

  before_validation :set_default_values

  default_scope { order '"order" ASC' }

  delegate :layer, to: :feature_display

  # Set java type. Was used to generate Geoserver layer query.
  # DEPRECATED: UI will query graph database to get feature values
  def set_java_type
    return java_type unless java_type_needed?

    _, type = layer.feature_class.attribute_types.find { |attr, _| attr == attribute_name }
    t = type.class.to_s.split("::").last
    t = VALID_TYPES.first if VALID_TYPES.exclude? t
    self.java_type = "java.lang.#{t}"
  end

  private

  def set_default_values
    self.name = (name.presence || attribute_name)
    self.order = order.present? ? order : (feature_display.feature_attributes.order(:order).last["order"] + 1)
    set_java_type
  end

  def java_type_needed?
    java_type_changed? || java_type.blank?
  end

  def attribute_must_exist
    errors.add :attribute_name, "does not exist" if layer.feature_class.column_names.exclude? attribute_name
  end
end
