# spec/factories/crisis_cells.rb
FactoryBot.define do
  factory :crisis_cell do
    organisation
    name { Faker::Company.unique.industry }
    color { Faker::Color.hex_color }
    created_at { Faker::Time.between from: 1.year.ago, to: Time.now }
    updated_at { Faker::Time.between from: created_at, to: Time.now }

    # Utilisation des valeurs par défaut définies dans le modèle
    trait :default do
      transient { default_cell_index { 0 } }

      name { CrisisCell::DEFAULT_CELLS[default_cell_index][:name] }
      color { CrisisCell::DEFAULT_CELLS[default_cell_index][:color] }
    end

    # Traits pour les cellules par défaut spécifiques
    CrisisCell::DEFAULT_CELLS.each_with_index do |cell, _index|
      trait :"default_#{cell[:name].parameterize.underscore}" do
        name { cell[:name] }
        color { cell[:color] }
      end
    end

    # Trait pour une cellule avec une cellule parente
    trait :with_report_to do
      association :report_to, factory: :crisis_cell
    end

    # Trait pour une cellule avec des conversations
    trait :with_conversations do
      transient { conversations_count { 2 } }

      after :create do |crisis_cell, evaluator|
        create_list :conversation, evaluator.conversations_count, crisis_cell: crisis_cell
      end
    end

    # Trait pour une cellule complète avec toutes les options
    trait :complete do
      with_report_to
      with_conversations
    end

    # Trait pour une cellule avec une icône (nécessite le module IconUploadable)
    trait :with_icon do
      icon { {io: File.open(Rails.root.join("spec/fixtures/files/sample_icon.png")), filename: "sample_icon.png"} }
    end
  end
end
