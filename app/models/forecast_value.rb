# frozen_string_literal: true
# == Schema Information
#
# Table name: forecast_values
#
#  id                   :integer          not null, primary key
#  value                :float            not null
#  occurs_at            :datetime         not null
#  feature_type         :string           not null
#  feature_id           :integer          not null
#  attribute_name       :string           not null
#  forecast_bulletin_id :integer          not null
#  time_interval        :integer          not null
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  human_readable_value :string(255)
#
# Indexes
#
#  index_forecast_values_on_feature_type_and_feature_id  (feature_type,feature_id)
#  index_forecast_values_on_forecast_bulletin_id         (forecast_bulletin_id)
#

##
# Represents a feature forecast value at a given time.
#
class ForecastValue < ApplicationRecord
  validates :value, uniqueness: {scope: %i[feature_id time_interval forecast_bulletin_id]}, presence: true

  belongs_to :forecast_bulletin, inverse_of: :forecast_values
  belongs_to :feature, polymorphic: true, inverse_of: :forecast_values

  before_validation :fill_missing_attributes
  validates :feature, presence: true
  validates :time_interval, presence: true
  validates :forecast_bulletin, presence: true

  delegate :forecastable_model, to: :forecast_bulletin

  before_save :calculate_occurence_date!

  # Returns a "Dependencies" alike model
  def to_graph_model
    {
      featureType: layer.feature_collection_name,
      featureId: feature_id.to_s,
      valuedAt: occurs_at,
      value: value,
      attributeName: attribute_name
    }
  end

  #
  # Returns the date at which the forecast occurs
  #
  # @param [Integer] time_interval The time interval in millisecond from the forecast bulletin time
  #
  # @return [Time] The Date/Time of the forecast value
  #
  def calculate_occurence_date time_interval
    laps = Integer(time_interval).send(forecastable_model.interval_type)
    fail ArgumentError, "Invalid time interval #{time_interval}" unless laps

    unless forecast_bulletin.issued_at
      fail ArgumentError, "Invalid forecast bulletin issued_at #{forecast_bulletin.issued_at}"
    end

    forecast_bulletin.issued_at + laps
  end

  def calculate_occurence_date!
    self.occurs_at = calculate_occurence_date(time_interval) if time_interval
  end

  def has_impact_on? feature_candidate
    feature_candidate.feature_dependency_configs.each do |config|
      right_klass = config.dependency == feature.layer
      right_instance = feature_candidate.send(config.feature_attribute) == feature.send(config.dependency_attribute)

      # puts "#{right_klass}\t#{config.dependency} #{feature.layer}"
      # puts "#{feature_candidate.class}##{config.feature_attribute} #{feature.class}##{config.dependency_attribute}"
      # puts "#{right_instance}\t#{feature_candidate.send(config.feature_attribute)} #{feature.send(config.dependency_attribute)}"
      return true if right_klass && right_instance
    end
    false
  end

  def feature_name
    name_attribute = forecast_bulletin.forecastable_model.name_attribute
    feature.public_send name_attribute
  end

  private

  #
  # Sets the default values
  #
  def fill_missing_attributes
    self.feature_type ||= forecastable_model.features[0].class.name
    self.attribute_name ||= forecastable_model.attribute_name
    calculate_occurence_date!
  end
end
