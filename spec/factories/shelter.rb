# spec/factories/shelters.rb
FactoryBot.define do
  factory :shelter do
    organisation
    location { create(:layer_with_features).features.first }
    # Optional attributes with default values
    accommodation_capacity { 100 }
    meal_capacity { 50 }
    comment { "Sample shelter" }
    facilities { {} }
    services { {} }
    hazard_limitation { {} }

    trait :invalid do
      location_id { nil }
    end

    trait :updated do
      comment { "Updated" }
    end
    # You might want to add more attributes depending on your needs
  end
end
