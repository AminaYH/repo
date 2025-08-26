# frozen_string_literal: true
# == Schema Information
#
# Table name: vehicles
#
#  id                :bigint           not null, primary key
#  comment           :text
#  current_lat       :string
#  current_lng       :string
#  fuel              :string
#  hazard_limitation :jsonb
#  license_required  :string
#  location_type     :string
#  location_id       :integer
#  name              :string
#  fuel              :string
#  range             :integer
#  passengers        :integer
#  license_required  :string
#  hazard_limitation :jsonb
#  plate_number      :string
#  comment           :text
#  organisation_id   :integer          not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  current_lat       :string
#  current_lng       :string
#
# Indexes
#
#  index_vehicles_on_location         (location_type,location_id)
#  index_vehicles_on_organisation_id  (organisation_id)
#

require "rails_helper"

RSpec.describe Vehicle, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
