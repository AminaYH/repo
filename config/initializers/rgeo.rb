# frozen_string_literal: true

RGeo::ActiveRecord::SpatialFactoryStore.instance.tap do |config|
  # Fetching large MULTIPOLYGON types from the db is very slow w/out this
  # config.default = RGeo::Geos.factory_generator(uses_lenient_assertions: true)
  # config.default = RGeo::Geos.factory_generator
end
