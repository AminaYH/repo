# spec/factories/roles.rb
FactoryBot.define do
  factory :role do
    sequence(:name) { |n| "role_#{n}" }

    trait :superadmin do
      name { "keyros" }
      precedence { 0 }  # Highest precedence
    end

    trait :admin do
      name { "admin" }
      precedence { 10 }
    end

    trait :owner do
      name { "owner" }
      precedence { 20 }
    end

    trait :editor do
      name { "editor" }
      precedence { 30 }
    end

    trait :operator do
      name { "operator" }
      precedence { 50 }
    end

    trait :commentator do
      name { "commentator" }
      precedence { 70 }
    end

    trait :user do
      name { "user" }
      precedence { 90 }  # Lowest precedence
    end
  end
end
