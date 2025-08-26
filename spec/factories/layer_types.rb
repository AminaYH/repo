# frozen_string_literal: true

# == Schema Information
#
# Table name: layer_types
#
#  id         :bigint           not null, primary key
#  is_default :boolean          default(FALSE)
#  name       :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
FactoryBot.define do
  factory :layer_type do
    sequence(:name) { |n| "Type##{n}" }
    ignore_name_verif { true }
  end

  factory :static_layer_type, parent: :layer_type do
    name { "Static" }
  end
end
