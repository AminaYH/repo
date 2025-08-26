# frozen_string_literal: true

FactoryBot.define do
  factory :vehicle do
    name { "Vehicle #{Faker::Vehicle.make_and_model}" }
    plate_number { Faker::Vehicle.license_plate }
    fuel { %w[petrol diesel electric hybrid].sample }
    range { Faker::Number.between from: 100, to: 1000 }
    passengers { Faker::Number.between from: 1, to: 8 }
    license_required { %w[none car truck motorcycle].sample }
    comment { Faker::Lorem.sentence }
    # hazard_limitation { {weather: %w[rain snow].sample, terrain: %w[mountain urban].sample} }
    organisation

    trait :invalid do
      name { nil } # Makes the record invalid (assuming name is required)
      plate_number { nil }
    end

    trait :updated do
      name { "Updated #{Faker::Vehicle.make_and_model}" }
      comment { "Recently updated vehicle details" }

      after :create, &:touch
    end
  end
end
