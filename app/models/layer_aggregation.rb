# frozen_string_literal: true

# == Schema Information
#
# Table name: layer_aggregations
#
#  id                                         :bigint           not null, primary key
#  mode(Layer aggregation mode)               :string           default("SINGLE"), not null
#  name(Layer aggregation name)               :string           not null
#  projections(Layer aggregation projections) :string           default("EPSG:4326"), not null
#  title(Layer aggregation title)             :string           not null
#  uuid                                       :uuid             not null
#  workspace(Geoserver workspace)             :string           default("topp"), not null
#  created_at                                 :datetime         not null
#  updated_at                                 :datetime         not null
#
class LayerAggregation < ApplicationRecord
  validates :name, presence: true, uniqueness: true, length: {maximum: 255}, format: {with: /\A[a-zA-Z0-9_]+\z/}
  validates :workspace, presence: true, length: {maximum: 255}
  validates :title, presence: true, length: {maximum: 255}
  validates :projections, presence: true, length: {maximum: 255}, format: {with: /\AEPSG:\d+\z/}
  validates :mode, presence: true, length: {maximum: 255}, inclusion: {in: %w[SINGLE NAMED CONTAINER EO]}
  has_and_belongs_to_many :layers, dependent: :destroy, inverse_of: :layer_aggregations, autosave: true
  has_and_belongs_to_many :maps, inverse_of: :layer_aggregations
  has_many :feature_public_displays, dependent: :destroy, as: :layer

  after_save :update_layer_aggregation_in_geoserver!

  def features_by_ids feature_ids
    layers.map { |layer| layer.features_by_ids(feature_ids) }
          .flatten.uniq
  end

  def calculate_bbox
    layer_bboxes = layers.map(&:calculate_bbox)
    min_x = layer_bboxes.map(&:min_x).min
    min_y = layer_bboxes.map(&:min_y).min
    max_x = layer_bboxes.map(&:max_x).max
    max_y = layer_bboxes.map(&:max_y).max
    outerring = RGeo::Geos.factory.linear_ring(
      [
        RGeo::Geos.factory.point(min_x, min_y),
        RGeo::Geos.factory.point(max_x, min_y),
        RGeo::Geos.factory.point(max_x, max_y),
        RGeo::Geos.factory.point(min_x, max_y),
        RGeo::Geos.factory.point(min_x, min_y)
      ]
    )
    polygon = RGeo::Geos.factory.polygon outerring
    RGeo::Cartesian::BoundingBox.create_from_geometry polygon
  end

  def update_layer_aggregation_in_geoserver!
    GeoserverServices::LayerGroup.new(self).generate_layer_group! if layers.any?
  end
end
