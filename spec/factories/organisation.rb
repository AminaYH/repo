# frozen_string_literal: true

FactoryBot.define do
  factory :organisation do
    name  { Faker::Company.name }
    nb_users { 5 }
    nb_admins { 2 }
    expire_at { Time.zone.now + 10.days }
    license { "Standard" }
    parent { nil }
  end

  factory :public_org do
    name  { "Public" }
    parent { nil }
  end
end
