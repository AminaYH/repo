# spec/factories/contacts.rb
FactoryBot.define do
  factory :contact do
    organisation
    first_name { Faker::Name.first_name }
    last_name { Faker::Name.last_name }
    title { Faker::Job.title }
    # email { Faker::Internet.email }
    # phone { Faker::PhoneNumber.phone_number }
    # alt_phone { Faker::PhoneNumber.phone_number }
    tags { %w[some tag] }

    # after(:build) do |contact|
    #   contact.phone = contact.phone
    #   contact.email = contact.email
    #   contact.alt_phone = contact.alt_phone
    # end

    trait :invalid do
      email { "abc" }
    end

    trait :updated do
      title { "Updated" }
    end
  end
end
