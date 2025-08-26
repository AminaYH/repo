# spec/factories/assets.rb
FactoryBot.define do
  factory :asset do
    association :organisation
    asset_type { %w[equipment tool machine vehicle device].sample }
    identifier { "ASSET-#{Faker::Number.number digits: 6}" }
    # time_efficient { "#{Faker::Number.between from: 1, to: 24} hours" }
    # hazard_limitation do
    #   {
    #     temperature: Faker::Number.between(from: -20, to: 50),
    #     humidity: Faker::Number.between(from: 0, to: 100),
    #     restrictions: %w[indoor outdoor weather_protected].sample
    #   }
    # end
    comment { Faker::Lorem.sentence }
    location { nil } # Optional polymorphic association

    trait :invalid do
      asset_type { nil } # Makes invalid (assuming required)
      identifier { nil } # Makes invalid (assuming required)
      organisation { nil } # Makes invalid (required by schema)
    end

    trait :updated do
      identifier { "UPDATED-#{Faker::Number.number digits: 6}" }
      comment { "Recently updated asset details" }

      after :create, &:touch
    end
  end
end
