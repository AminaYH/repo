# frozen_string_literal: true
# == Schema Information
#
# Table name: forecastable_model_entries
#
#  id                    :integer          not null, primary key
#  name                  :string           not null
#  forecastable_model_id :integer          not null
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#
# Indexes
#
#  index_forecastable_model_entries_on_forecastable_model_id  (forecastable_model_id)
#

class ForecastableModelEntry < ApplicationRecord
  belongs_to :forecastable_model, inverse_of: :forecastable_model_entries, optional: true
  has_many :forecast_values, dependent: :destroy, as: :feature

  validates :name, presence: true

  delegate :forecast_alternative_or_default, to: :forecastable_model

  # Nested attribute validation doesn't work with this association
  # because parent is not found on create
  # validates :forecastable_model, presence: true

  # Returns the value of the feature at the given forecast date
  # @param [Time] forecast_date
  # @param [Hash] options
  # @option options [ForecastAlternative] :forecast_alternative
  # @option options [Integer] :time_interval
  # @return [Float]
  def forecasted_value_at forecast_date, options = {}
    forecast_date += options[:time_interval].to_i.hours if options[:time_interval].present?

    forecast_values.joins(:forecast_bulletin)
                   .where(forecast_bulletins: {
                            forecast_alternative: forecast_alternative_or_default(options[:forecast_alternative])
                          },
                          occurs_at: forecast_date)
                   .first&.value
  end
end
