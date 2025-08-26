# frozen_string_literal: true

class AddGeoserverQueryToLayers < ActiveRecord::Migration[6.0]
  def change
    add_column :layers, :geoserver_query, :text, comment: "Geoserver query"
  end
end
