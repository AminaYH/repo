# frozen_string_literal: true

# == Schema Information
#
# Table name: maps
#
#  id                    :bigint           not null, primary key
#  default_zoom          :integer          default(15)
#  latitude              :float            default(48.85), not null
#  longitude             :float            default(2.34), not null
#  name                  :string           not null
#  show_resources_on_map :boolean
#  slug                  :string
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  organisation_id       :bigint
#
# Indexes
#
#  index_maps_on_organisation_id  (organisation_id)
#
# Foreign Keys
#
#  fk_rails_...  (organisation_id => organisations.id)
#

##
# Represents a Map displayable with the UI
class Map < ApplicationRecord
  has_and_belongs_to_many :layers
  has_and_belongs_to_many :layer_aggregations
  has_and_belongs_to_many :users
  has_many :public_maps, dependent: :destroy
  belongs_to :organisation
  validates :name, presence: true, uniqueness: {scope: [:organisation_id]}
  validates :slug, presence: true, uniqueness: {scope: [:organisation_id]}

  accepts_nested_attributes_for :layers, :users

  before_validation :set_slug
  before_destroy :unset_default_user

  def set_slug
    self.slug = I18n.transliterate(name).gsub(/\W/, "").downcase
  end

  def add_layers layers
    self.layers << layers
    layers.each { |layer| LayerManager.refresh_tegola layer, map_model: self }
  end

  def make_sub_map attributes = {}, clone_layers = false
    organisation = attributes[:organisation] || organisation
    if organisation.id != self.organisation.id || clone_layers
      if clone_layers.in? [true, false]
        clone_layers = layers.where.not(layer_type: [LayerType.background, LayerType.provider, LayerType.scenario])
      end

      layers = self.layers.where.not(id: clone_layers.map(&:id)) +
               clone_layers.filter_map do |layer|
                 filter = organisation.filter
                 filter += %( OR (filter IN ('Autoroute','Nationale','Départementale'))
                  AND ST_intersects(wkb_geometry, (SELECT ST_buffer(ST_union(wkb_geometry),5000) FROM public.iris_features WHERE #{filter}))
                 ).gsub("\n"," ") if layer.name == "Axes routiers"
                 next if layer.features.where(filter).none?

                 layer.make_child organisation: organisation, filter:, suspend_tegola_update: true
               end
    else
      layers = self.layers
    end

    new_map = dup
    new_map.assign_attributes attributes

    addr = organisation.layers.adress.first
    if addr
      extents = addr.features.select("ST_asText(St_extent(ST_transform(wkb_geometry,4326)))")[0]["st_astext"]
      extents = extents.slice 9, extents.length - 11
      bounds = extents.split(",").map { |s| s.split.map(&:to_f) }
                      .slice(0, 4)
      new_map.latitude = bounds[0][1] + ((bounds[2][1] - bounds[0][1]) / 2)
      new_map.longitude = bounds[0][0] + ((bounds[2][0] - bounds[0][0]) / 2)
      width = (bounds[2][0] - bounds[0][0]).abs
      new_map.default_zoom = if width > 0.1
                               11
                             elsif width > 0.05
                               12
                             elsif width > 0.015
                               13
                             else
                               14
                             end
    end

    new_map.save
    new_map.add_layers layers
    new_map
  end

  private

  def unset_default_user
    User.where(default_map: self).update_all(default_map_id: nil)
  end
end
