# spec/factories/messages.rb
FactoryBot.define do
  factory :message do
    association :conversation, factory: :conversation
    association :user, factory: :user
    content { Faker::Lorem.sentence }
    created_at { Time.current }
    updated_at { Time.current }

    trait :with_attachment do
      after :build do |message|
        message.attachments.attach(
          io: File.open(Rails.root.join("spec/fixtures/files/sample.pdf")),
          filename: "sample.pdf",
          content_type: "application/pdf"
        )
      end
    end

    trait :old do
      created_at { 1.day.ago }
      updated_at { 1.day.ago }
    end

    trait :recent do
      created_at { Time.current }
      updated_at { Time.current }
    end
  end
end
