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

require "rails_helper"

RSpec.describe ForecastAlternative, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
