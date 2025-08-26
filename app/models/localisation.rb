# == Schema Information
#
# Table name: localisations
#
#  id               :bigint           not null, primary key
#  latitude         :float            not null
#  localisable_type :string           not null
#  longitude        :float            not null
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  localisable_id   :bigint           not null
#
# Indexes
#
#  index_localisations_on_localisable  (localisable_type,localisable_id)
#
class Localisation < ApplicationRecord
  belongs_to :localisable, polymorphic: true
  validates :latitude, :longitude, presence: true
end
