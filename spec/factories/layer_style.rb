# frozen_string_literal: true

# == Schema Information
#
# Table name: layer_styles
#
#  id              :bigint           not null, primary key
#  icons           :jsonb
#  rules           :jsonb
#  used_attributes :jsonb
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  layer_id        :bigint           not null
#
# Indexes
#
#  index_layer_styles_on_layer_id  (layer_id)
#
# Foreign Keys
#
#  fk_rails_...  (layer_id => layers.id)
#
FactoryBot.define do
  factory :layer_style do
    transient { rules_count { 1 } }
    layer { create :layer, layer_type_name: LayerType::DYNAMIC }
    skip_geoserver_management { true }
  end
end
