# frozen_string_literal: true

# == Schema Information
#
# Table name: public_maps
#
#  id         :bigint           not null, primary key
#  background :string
#  css        :text
#  enabled    :boolean          default(TRUE)
#  height     :float
#  js         :text
#  lat        :float            not null
#  layers     :jsonb
#  lon        :float            not null
#  style      :jsonb
#  uuid       :uuid             not null
#  width      :float
#  zoom       :float            not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  map_id     :bigint           not null
#
# Indexes
#
#  index_public_maps_on_map_id  (map_id)
#  index_public_maps_on_uuid    (uuid) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (map_id => maps.id)
#
class PublicMap < ApplicationRecord
  belongs_to :map, dependent: :destroy
  attr_accessor :server

  after_save_commit :build_map

  private

  def build_map
    unless server
      fail ArgumentError, "Cannot save without attribute public_map.server specified, The main domain specified"
    end

    endpoint = "#{server}/pub/#{uuid}"
    style["sources"].each do |k, v|
      next if layers.exclude? k

      v["tiles"] = ["#{endpoint}/#{k}/{z}/{x}/{y}.pbf"]
      v["url"] = "#{endpoint}/#{k}.json"
    end
    bindings = as_json
    bindings[:server] = server
    bindings[:endpoint] = endpoint
    js = [
      File.read("node_modules/maplibre-gl/dist/maplibre-gl.js"),
      File.read("node_modules/axios/dist/axios.min.js"),
      ERB.new(File.read("app/assets/javascripts/map.js")).result_with_hash(bindings)
    ].join(" ")
    css = [
      File.read("node_modules/maplibre-gl/dist/maplibre-gl.css"),
      File.read("app/assets/stylesheets/public-map.css")
    ].join(" ")
    update_columns style:, js:, css: # rubocop:disable Rails/SkipsModelValidations
  end
end
