# frozen_string_literal: true

FactoryBot.define do
  factory :user do
    username { Faker::Name.name }
    email { Faker::Internet.email }
    password { Faker::Internet.password special_characters: true }
    organisation
    role { Role.user }
    confirmed_at { Time.zone.now }
    # Add additional fields as required via your User model
    trait :admin do
      role { Role.admin }
    end
    trait :editor do
      role { Role.editor }
    end
    trait :commentator do
      role { Role.commentator }
    end
    trait :owner do
      role { Role.owner }
    end
    trait :superadmin do
      role { Role.find_by name: Role::SUPERADMIN }
      organisation {Organisation.public_org }
    end
  end
end
