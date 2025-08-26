# frozen_string_literal: true

FactoryBot.define do
  factory :layer_feature_evaluator do
    type { LayerFeatureEvaluator.default.to_s }
    # feature_variable { build(:feature_variable) }

    after(:create, &:reload) # Needed to get DB-generated UUID
  end

  factory :layer_feature_evaluator_legacy, parent: :layer_feature_evaluator, class: "LayerFeatureEvaluator::Legacy" do
    type { "LayerFeatureEvaluator::Legacy" }
  end

  factory :layer_feature_evaluator_swimwater_openings,
          parent: :layer_feature_evaluator,
          class: "LayerFeatureEvaluator::SwimwaterOpenings" do
    type { "LayerFeatureEvaluator::SwimwaterOpenings" }
    feature_variable { create :feature_variable_with_data }
  end
end
