# frozen_string_literal: true

after :layers do
  return if Organisation.public_org.maps.any? # Seed already planted

  Map.create(
    name: Organisation.public_org.name,
    longitude: 1.8883,
    latitude: 46.6033,
    default_zoom: 7,
    organisation: Organisation.public_org
  )

  Map.first.layers = Layer.all
end
