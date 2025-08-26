# frozen_string_literal: true
# == Schema Information
#
# Table name: shelter_staffs
#
#  id         :integer          not null, primary key
#  shelter_id :integer          not null
#  contact_id :integer          not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_shelter_staffs_on_contact_id  (contact_id)
#  index_shelter_staffs_on_shelter_id  (shelter_id)
#

require "rails_helper"

RSpec.describe ShelterStaff, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
