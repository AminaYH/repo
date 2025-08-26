FactoryBot.define do
  factory :action_plan_trigger do
    association :action_plan
    association :layer
  end
end
