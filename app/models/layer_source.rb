# frozen_string_literal: true

# == Schema Information
#
# Table name: layer_sources
#
#  id                :bigint           not null, primary key
#  fields            :json
#  is_child_default  :boolean          default(FALSE)
#  is_import_default :boolean          default(FALSE)
#  name              :string
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#

##
# Represents a layer data source type :
# * TileWMS
# * OSM
# * TileJSON
# * [...] (see db/seeds.rb)
class LayerSource < ApplicationRecord
  has_many :layers

  def self.import_default
    @@import_default ||= LayerSource.find_by is_import_default: true
  end

  def self.child_default
    @@child_default ||= LayerSource.find_by is_child_default: true
  end
end
