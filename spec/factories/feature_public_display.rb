# frozen_string_literal: true

FactoryBot.define do
  factory :feature_public_display do
    transient { feature_attribute { "name" } }
    public_name { "Name" }
    layer { create :layer, feature_attributes: [feature_attribute] }
    attribute_name { feature_attribute }
    column_name { feature_attribute }
    position { 1 }
  end
end
