# spec/factories/conversations.rb
FactoryBot.define do
  factory :conversation do
    association :user, factory: :user
    association :context, factory: :context
    association :crisis_cell, factory: :crisis_cell
    association :commentable, factory: :context
    visibility { %w[public private crisis_cell].sample }
    created_at { Faker::Time.between from: 1.year.ago, to: Time.now }
    updated_at { Faker::Time.between from: created_at, to: Time.now }

    trait :with_context_commentable do
      commentable { create :context }
    end

    trait :with_event_commentable do
      commentable { create :event }
    end

    trait :with_message_commentable do
      commentable { create :message }
    end

    # Visibility
    trait :public do
      visibility { "public" }
    end

    trait :private do
      visibility { "private" }
    end

    trait :crisis_cell_visibility do
      visibility { "crisis_cell" }
    end

    trait :with_messages do
      transient { messages_count { 2 } }

      after :create do |conversation, evaluator|
        create_list :message, evaluator.messages_count, conversation: conversation
      end
    end
  end
end
