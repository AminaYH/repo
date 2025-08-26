# frozen_string_literal: true

# == Schema Information
#
# Table name: forecastable_models
#
#  id                :bigint           not null, primary key
#  attribute_name    :string           not null
#  display_intervals :jsonb
#  forecasted_type   :string
#  functional_type   :string           default("map_day")
#  interval_type     :string           default("hours"), not null
#  layer_paint       :jsonb
#  name              :string           not null
#  time_intervals    :jsonb            not null, is an Array
#  type              :string           default("ForecastableModel::UserDefined"), not null
#  unit              :string
#  variable_name     :string           default("Hauteur d'eau")
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  organisation_id   :bigint
#
# Indexes
#
#  index_forecastable_models_on_organisation_id  (organisation_id)
#
# Foreign Keys
#
#  fk_rails_...  (organisation_id => organisations.id)
#
require "English"
class ForecastableModel
  # Represents a forecastable layer
  # A forecastable layer is a layer that can be forecasted
  # It is composed of a set of sources, each source being a layer feature
  class Layer < ForecastableModel
    before_validation :validate_model_existence, if: -> { type == "ForecastableModel::Layer" }
    validates :attribute_name, presence: true, uniqueness: {scope: :forecasted_type}

    def model
      Object.const_get forecasted_type
    end

    def name_attribute
      attribute_name.to_sym
    end

    def raw_sources
      sql_attributes = [attribute_name]
      sql_attributes += forecasted_class.attribute_types
                                        .except(*[attribute_name, FeatureClass::GEOM_ATTR].flatten)
                                        .reject { |_attr, type| type.instance_of?(ActiveRecord::ConnectionAdapters::PostgreSQL::OID::Jsonb) } # rubocop:disable Layout/LineLength
                                        .map { |attr, _type| "MIN(#{attr}) as #{attr}" }
      forecasted_class.group(attribute_name).select(sql_attributes)
    rescue StandardError
      Rails.logger.error "Error while fetching sources for #{name}"
      raise $ERROR_INFO
    end
    alias features raw_sources

    def sources
      raw_sources.order("#{attribute_name}": :asc)
                 .map do |forecasted_instance|
        OpenStruct.new(
          {
            name: forecasted_instance.public_send(attribute_name),
            id: forecasted_instance.id,
            type: forecasted_instance.class.name
          }
        )
      end
    end

    # Returns the feature class associated to the forecastable model
    # @return [FeatureClass]
    # @raise [NameError] if the feature class does not exist
    # @raise [ArgumentError] if the feature class is not a feature class
    def forecasted_class
      @forecasted_class_tries ||= 0
      klass = forecasted_type.constantize
      throw ArgumentError unless klass.superclass.name == "FeatureClass"
      klass
    rescue NameError
      @forecasted_class_tries += 1
      if @forecasted_class_tries < 3
        Rails.logger.warn "Error while fetching forecasted class for #{name}: #{forecasted_type} does not exist, reloading all feature classes"
        ::Layer.imported.all.find_each(&:feature_class) # Force load of all feature classes
        retry
      end
      Rails.logger.error "Error while fetching forecasted class for #{name}: #{forecasted_type} does not exist"
      nil
    end

    def layer
      forecasted_class&.layer
    end

    def validate_model_existence
      model = Object.const_get forecasted_type
      throw NameError unless model.is_a? Class

      throw ArgumentError if model.attribute_names.exclude? "ogc_fid"
    rescue NameError, TypeError
      errors.add :forecasted_type, "must exist"
    rescue ArgumentError
      errors.add :forecasted_type, "#{forecasted_type} is not a feature class"
    end
  end
end
