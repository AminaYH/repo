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

class ShelterStaff < ApplicationRecord
  belongs_to :shelter
  belongs_to :contact
end
