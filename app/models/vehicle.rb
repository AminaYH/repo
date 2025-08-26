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

class Vehicle < ApplicationRecord
  include Eventable
  include ResourceSharable
  include Localisable

  belongs_to :location, polymorphic: true, optional: true, dependent: nil
  belongs_to :organisation
  accepts_nested_attributes_for :localisation, allow_destroy: true

  validates :name, presence: true, unless: -> { plate_number.present? }
  validates :plate_number, presence: true, unless: -> { name.present? }

  default_scope { order updated_at: :desc }

  def event_details
    "#{name} #{plate_number}"
  end
end
