# frozen_string_literal: true
# == Schema Information
#
# Table name: forecast_alternatives
#
#  id                    :integer          not null, primary key
#  name                  :string
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  forecastable_model_id :integer          not null
#
# Indexes
#
#  index_forecast_alternatives_on_forecastable_model_id  (forecastable_model_id)
#

class ForecastAlternative < ApplicationRecord
  belongs_to :forecastable_model
  has_many :forecast_bulletins, dependent: :destroy

  validates :name, presence: true
  validates :name, uniqueness: {scope: %i[forecastable_model_id]}

  delegate :time_intervals, to: :forecastable_model
end
