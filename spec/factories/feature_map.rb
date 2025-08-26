# frozen_string_literal: true

FactoryBot.define do
  factory :feature_map do
    attribute_name { "name" }
    # filterable { create(:l) }
    comparator { ">" }
    attribute_value { 0 }
  end
end
