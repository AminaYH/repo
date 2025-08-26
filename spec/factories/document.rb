# spec/factories/document.rb
FactoryBot.define do
  factory :document do
    association :organisation
    title { "Document #{Faker::Lorem.words(number: 3).join(' ')}" }
    folder_path { "/documents/#{Faker::Number.number(digits: 3)}" }

    trait :with_file do
      after(:build) do |document|
        document.file.attach(
          io: File.open(Rails.root.join('spec', 'fixtures', 'files', 'sample.pdf')),
          filename: 'sample.pdf',
          content_type: 'application/pdf'
        )
      end
    end

    trait :with_preview_image do
      after(:build) do |document|
        document.preview_image.attach(
          io: File.open(Rails.root.join('spec', 'fixtures', 'files', 'preview.jpg')),
          filename: 'preview.jpg',
          content_type: 'image/jpeg'
        )
      end
    end

    trait :with_placemark do
      association :placemark, factory: :placemark
    end

    trait :with_preview_url do
      preview_url { Faker::Internet.url }
    end
  end
end
