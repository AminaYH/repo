# == Schema Information
#
# Table name: placemarks
#
#  id              :bigint           not null, primary key
#  latitude        :float
#  longitude       :float
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  organisation_id :bigint           not null
#  user_id         :bigint           not null
#
# Indexes
#
#  index_placemarks_on_organisation_id  (organisation_id)
#  index_placemarks_on_user_id          (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (organisation_id => organisations.id)
#  fk_rails_...  (user_id => users.id)
#
class Placemark < ApplicationRecord
  has_many :documents, dependent: :destroy
  belongs_to :organisation
  validates :latitude, presence: true, numericality: {greater_than_or_equal_to: -90, less_than_or_equal_to: 90}
  validates :longitude, presence: true, numericality: {greater_than_or_equal_to: -180, less_than_or_equal_to: 180}
  belongs_to :user
end
