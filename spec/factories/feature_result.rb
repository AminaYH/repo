# frozen_string_literal: true

FactoryBot.define do
  factory :feature_result do
    transient do
      layer { create :layer }
      layer_feature { layer.feature_class.create! layer_id: layer.id }
    end
    feature_type { layer_feature.class.to_s }
    feature_id { layer_feature.id }

    is_functional { true }
    value_at { Time.current }
    result_registering { create :result_registering }
    estimated_by { create :forecast_bulletin }
    evaluated_by do
      create :layer_feature_evaluator, feature_variable: create(:feature_variable, layer_id: feature.layer.id)
    end
  end
end
