# frozen_string_literal: true

FactoryBot.define do
  factory :forecast_alternative do
    sequence(:name) { |n| "Alternative##{n}" }
    forecastable_model { create :forecastable_model }
  end
end
