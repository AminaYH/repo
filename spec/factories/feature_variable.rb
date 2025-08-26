# frozen_string_literal: true

FactoryBot.define do
  factory :feature_variable do
    sequence(:name) { |n| "Source##{n}" }
    variable_type { "number" }
    layer { create :layer }
    layer_feature_evaluator_attributes { build(:layer_feature_evaluator).attributes }

    # after(:create) do |variable|
    #   variable.layer_feature_evaluator = create(:layer_feature_evaluator, feature_variable: variable)
    # end
  end

  factory :feature_variable_with_data, class: "FeatureVariable" do
    sequence(:name) { |n| "Source##{n}" }
    variable_type { "number" }
    layer { create :layer }
    layer_feature_evaluator_attributes { build(:layer_feature_evaluator).attributes }

    after :create do |variable|
      variable.layer.features.create name: "ABC", layer_id: variable.layer.id, ogc_fid: 1
    end

    # after(:create) do |variable|
    #   variable.layer_feature_evaluator = create(:layer_feature_evaluator, feature_variable: variable)
    # end
  end
end
