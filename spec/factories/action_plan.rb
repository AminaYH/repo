FactoryBot.define do
  factory :action_plan do
    association :organisation
    sequence(:name) { |n| "Plan ##{n}" }
    comment { "Some comment" }
    cost { 100 }
    cost_unit { "USD" }
    reputation_impact { 3 }
    stakes_relation { "apply_to" }

    transient do
      with_triggers { true }
    end

    after(:create) do |plan, evaluator|
      next unless evaluator.with_triggers

      scenario_type = create(:layer_type, name: "scenario")
      layer = create(:layer, layer_type: scenario_type)
      create(:action_plan_trigger, action_plan: plan, layer: layer)
      create(:action_plan_validity_trigger, action_plan: plan, layer: layer)
    end
  end
end

