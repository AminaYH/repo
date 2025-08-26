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
class ForecastableModel
  class UserDefined < ForecastableModel
    before_validation :validate_model_is_null
    has_many :forecastable_model_entries, dependent: :destroy, foreign_key: :forecastable_model_id
    accepts_nested_attributes_for :forecastable_model_entries, allow_destroy: true

    has_many :features,
             lambda { |model|
               where(forecastable_model_id: model.id)
             },
             class_name: "ForecastableModelEntry",
             foreign_key: "forecastable_model_id"

    def self.available_for_forecast
      ForecastableModel.all.map(&:model)
    end

    def model
      Object.const_get forecasted_type
    end

    def sources
      forecastable_model_entries
    end

    private

    def validate_model_is_null
      return if forecasted_type.blank?

      model = Object.const_get forecasted_type
      throw NameError unless model.is_a? Class
      errors.add :forecasted_type, "must not exist" if model.nil?
    rescue NameError
      true # Valid
    end
  end
end
