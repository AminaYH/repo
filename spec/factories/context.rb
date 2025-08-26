# spec/factories/contexts.rb
FactoryBot.define do
  factory :context do
    association :organisation, factory: :organisation
    title { Faker::Lorem.sentence word_count: 3 }
    context_type { %w[meeting project event training].sample }
    start_date { Faker::Date.between from: 1.year.ago, to: Date.today }
    end_date { Faker::Date.between from: start_date, to: 1.year.from_now }
    created_at { Faker::Time.between from: 1.year.ago, to: Time.now }
    updated_at { Faker::Time.between from: created_at, to: Time.now }

    trait :with_conversations do
      transient { conversations_count { 2 } }

      after :create do |context, evaluator|
        create_list :conversation, evaluator.conversations_count, context: context
      end
    end

    trait :past do
      start_date { Faker::Date.between from: 2.years.ago, to: 1.year.ago }
      end_date { Faker::Date.between from: start_date, to: start_date + 30.days }
    end

    trait :current do
      start_date { Faker::Date.between from: 30.days.ago, to: Date.today }
      end_date { Faker::Date.between from: Date.today, to: 30.days.from_now }
    end

    trait :future do
      start_date { Faker::Date.between from: Date.today, to: 1.year.from_now }
      end_date { Faker::Date.between from: start_date, to: start_date + 30.days }
    end
  end
end
