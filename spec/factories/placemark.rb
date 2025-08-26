# spec/factories/placemarks.rb
FactoryBot.define do
  factory :placemark do
    # Basic attributes with valid coordinates
    latitude { Faker::Address.latitude.to_f }
    longitude { Faker::Address.longitude.to_f }

    # Associations
    association :organisation, factory: :organisation
    association :user, factory: :user

    # Timestamps
    created_at { Time.current }
    updated_at { Time.current }

    # Traits for common scenarios
    trait :with_documents do
      after :create do |placemark|
        create_list :document, 3, placemark: placemark
      end
    end

    trait :invalid_coordinates do
      latitude { 91.0 } # Invalid (greater than 90)
      longitude { 181.0 } # Invalid (greater than 180)
    end

    # # Factory for associated documents
    # factory :document, class: "Document" do
    #   sequence(:title) { |n| "Document #{n}" }
    #   content { "Sample document content" }
    #   association :placemark
    # end
  end
end
