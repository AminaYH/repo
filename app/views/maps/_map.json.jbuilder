# frozen_string_literal: true

# json.key_format! camelize: :lower
json.extract! map, :id, :name, :longitude, :latitude, :default_zoom
json.show_resources_on_map map.show_resources_on_map?
json.version 8
json.glyphs "https://data.geopf.fr/annexes/ressources/vectorTiles/fonts/{fontstack}/{range}.pbf"
json.sources do
  @map.layers.where("layer_source_id IN (3,5,6)").includes([:layer_type]).find_each do |layer|
    json.set! layer.name.downcase do
      json.type layer.geometry_type == "raster-dem" ? "raster-dem" : "raster"
      json.tileSize layer.geometry_type == "raster-dem" ? 128 : 256
      json.tiles [layer.source_url]
      if layer.attributions.present?
        json.attribution layer.attributions
      elsif layer.child? && layer.parent&.attributions.present?
        json.attribution layer.parent.attributions
      end
    end
  end
  @map.layers.where("layer_source_id NOT IN (3,5,6)").includes([:original_layer])
      .map { |layer| [layer.tegola_map(map.slug), layer] }
      .uniq { |tegola_map_name, _layer| tegola_map_name }
      .each do |tegola_map_name, layer|
    json.set! tegola_map_name do
      json.type "vector"
      json.tiles ["#{request.protocol}#{request.host_with_port}/p/maps/#{tegola_map_name}/{z}/{x}/{y}.pbf?md5=#{secure_link_md5("maps", tegola_map_name, request.remote_ip)}"] # rubocop:disable Style/MethodCallWithArgsParentheses,Layout/LineLength
      json.url "#{request.protocol}#{request.host_with_port}/p/capabilities/#{tegola_map_name}?md5=#{secure_link_md5("capabilities", tegola_map_name, request.remote_ip)}" # rubocop:disable Layout/LineLength,Style/MethodCallWithArgsParentheses
      if layer.attributions.present?
        json.attribution layer.attributions
      elsif layer.child? && layer.parent&.attributions.present?
        json.attribution layer.parent.attributions
      end
    end
  end
end

json.layers @map.layers.where.not(geometry_type: "raster-dem").includes(
  %i[
    layer_type
    feature_public_displays
  ]
).ordered_for_display do |layer|
  next if [5, 7].include? layer.layer_type_id

  json.id layer.id.to_s
  json.uuid layer.uuid
  json.name layer.name
  if [3, 5, 6].include? layer.layer_source_id
    json.type "raster"
    json.paint { json.set! "raster-opacity", 1 }
    json.source layer.name.downcase
  else
    json.type layer.geometry_type
    json.paint do
      if layer.geometry_type == "symbol"
        json.set! "icon-opacity", 1
      else
        json.set! layer.geometry_type + "-opacity", 1
      end
      json.merge! layer.paint
    end
    if !layer.zoom_level.nil?
      json.minzoom layer.zoom_level
    elsif layer.layer_type_id == 3
      json.minzoom 14
    end
    json.source layer.tegola_map(map.slug)
    json.source_layer layer.layers
    json.impact_layer layer.parent.layers if layer.derived?
    json.impact_id layer.parent.id if layer.derived?
  end
  json.layer_type layer.layer_type.name
  json.icon "/layers/#{layer.id}/icon.svg"
  json.attributions layer.attributions
  json.public_names(
    layer.feature_public_displays.map { |att|
      [
        att.column_name,
        att.public_name
      ]
    } + (if layer.layer_source.name == "Derived layer"
           layer.parent.feature_public_displays.map { |att| [att.column_name, att.public_name] }
         else
           []
         end)
  )

  json.layout do
    json.set! "visibility", layer.is_visible_by_default ? "visible" : "none"
  end
end

if @map.layers.find_by geometry_type: "raster-dem"
  json.terrain do
    json.source @map.layers.find_by(geometry_type: "raster-dem").name.downcase
    # json.exaggeration 0.5
  end
end

json.users @map.users do |user|
  json.id user.id
  json.username user.username
end
json.layer_aggregations @map.layer_aggregations do |aggregation|
  json.source_type "TileWMS"
  json.id aggregation.id
  json.uuid aggregation.uuid
  json.name aggregation.title
  json.projection aggregation.projections.to_s
  json.url "/geoserver/topp/wms"
  json.type "dynamic"
  json.format "image/png"
  json.version "1.1.1"
  json.layers aggregation.name
end
json.url map_url(map, format: :json)
