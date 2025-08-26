# frozen_string_literal: true

# == Schema Information
#
# Table name: public_maps
#
#  id         :bigint           not null, primary key
#  background :string
#  css        :text
#  enabled    :boolean          default(TRUE)
#  height     :float
#  js         :text
#  lat        :float            not null
#  layers     :jsonb
#  lon        :float            not null
#  style      :jsonb
#  uuid       :uuid             not null
#  width      :float
#  zoom       :float            not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  map_id     :bigint           not null
#
# Indexes
#
#  index_public_maps_on_map_id  (map_id)
#  index_public_maps_on_uuid    (uuid) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (map_id => maps.id)
#
require "rails_helper"

RSpec.describe PublicMap, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
