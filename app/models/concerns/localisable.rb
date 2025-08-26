module Localisable
  extend ActiveSupport::Concern

  included do
    has_one :localisation, as: :localisable, dependent: :destroy
    accepts_nested_attributes_for :localisation, allow_destroy: true
  end

  def current_lat
    return unless localisation

    localisation.latitude
  end

  def current_lng
    return unless localisation

    localisation.longitude
  end

  def current_lat= value
    localisation ? localisation.update(latitude: value) : build_localisation(latitude: value)
  end

  def current_lng= value
    localisation ? localisation.update(longitude: value) : build_localisation(longitude: value)
  end
end
