# frozen_string_literal: true
# == Schema Information
#
# Table name: assets
#
#  id                :integer          not null, primary key
#  organisation_id   :integer          not null
#  asset_type        :string
#  identifier        :string
#  time_efficient    :interval
#  hazard_limitation :jsonb
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  comment           :text
#  location_type     :string
#  location_id       :integer
#
# Indexes
#
#  index_assets_on_location         (location_type,location_id)
#  index_assets_on_organisation_id  (organisation_id)
#

require "rails_helper"

RSpec.describe Asset, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
