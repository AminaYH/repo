# frozen_string_literal: true

FactoryBot.define do
  factory :forecast_bulletin do
    sequence(:name) { |n| "Bulletin ##{n}" }
    issued_at { Time.zone.now }
    ignore_graph_db { true }
    forecast_alternative { create :forecast_alternative }
    forecast_values_attributes { [] }
    layers { "some_layer" }

    trait :with_requirements do
      transient { requirement_count { 0 } }

      after :create do |bulletin, evaluator|
        evaluator.requirement_count.times { create :requirement, dependency: bulletin.forecastable_model }
      end
    end

    trait :with_forecasts do
      transient do
        forecast_time_intervals { [24, 48, 72] }
        feature_count { 0 }
      end
      forecast_values_attributes do
        values = []
        feature_count.times do
          klass = layer.feature_class
          sleep 0.5 until layer.feature_class.table_exists? || Time.zone.now > Time.zone.now + 3.seconds
          value_feature = klass.create! layer_id: layer.id
          forecast_time_intervals.each do |time_interval|
            values << build(
              :forecast_value,
              value: rand,
              time_interval: time_interval,
              feature: value_feature
            ).attributes
          end
        end
        values
      end
    end
  end

  factory :forecast_bulletin_with_requirements, parent: :forecast_bulletin, traits: [:with_requirements]
end
