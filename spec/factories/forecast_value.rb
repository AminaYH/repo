# frozen_string_literal: true

FactoryBot.define do
  factory :forecast_value do
    forecast_bulletin
    attribute_name { "current_value" }
    sequence :time_interval
    occurs_at { Time.zone.now + 24.hours }
    value { rand }
  end
end
