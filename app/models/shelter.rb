# frozen_string_literal: true

# == Schema Information
#
# Table name: shelters
#
#  id                     :bigint           not null, primary key
#  accommodation_capacity :integer
#  accommodation_filling  :integer
#  comment                :text
#  facilities             :jsonb
#  food_reserve           :interval
#  hazard_limitation      :jsonb
#  location_type          :string           not null
#  meal_capacity          :integer
#  meal_filling           :integer
#  season_from_doy        :integer
#  season_to_doy          :integer
#  services               :jsonb
#  time_efficient         :interval
#  water_reserve          :interval
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  contact_id             :bigint
#  location_id            :bigint           not null
#  organisation_id        :bigint           not null
#
# Indexes
#
#  index_shelters_on_contact_id       (contact_id)
#  index_shelters_on_location         (location_type,location_id)
#  index_shelters_on_organisation_id  (organisation_id)
#
# Foreign Keys
#
#  fk_rails_...  (contact_id => contacts.id)
#  fk_rails_...  (organisation_id => organisations.id)
#
class Shelter < ApplicationRecord
  include Eventable
  include ResourceSharable

  belongs_to :organisation
  belongs_to :location, polymorphic: true
  has_many :shelter_hosteds, dependent: :destroy
  has_many :hosted, through: :shelter_hosteds, source: :contact
  has_many :shelter_staffs, dependent: :destroy
  has_many :staff, through: :shelter_staffs, source: :contact

  default_scope { order updated_at: :desc }

  def event_details
    location.label
  end
end
