class VehicleBroadcastJob < ApplicationJob
  queue_as :default

  VITESSE_PAR_DEFAUT = 80.0 # en m/s
  ROAD_NAME = "Tronçons de route".freeze

  def perform organisation, vehicle_id, coordinates_json, costs_json
    return if stop_requested? organisation

    coordinates = JSON.parse coordinates_json
    costs = JSON.parse costs_json

    return if coordinates.size < 2

    path = [coordinates.first]

    (1...coordinates.size).each do |i|
      break if stop_requested? organisation

      from = path.last
      to = coordinates[i]
      path << to

      cost = ((costs[i - 1] && costs[i - 1]["cost"]) || 10.0).to_f
      troncon_id = (costs[i - 1] && costs[i - 1]["id"]) || nil

      vitesse = get_average_speed(troncon_id, organisation) || VITESSE_PAR_DEFAUT
      duration = cost / vitesse
      nb_points = duration.ceil

      interpolated = interpolate_coords from, to, nb_points

      interpolated.each do |coord|
        break if stop_requested? organisation

        ActionCable.server.broadcast("VehicleChannel", {vehicle_id: vehicle_id, coordinates: [coord], cost: cost})

        vehicle = Vehicle.find_by id: vehicle_id
        vehicle.localisation.update latitude: coord[1], longitude: coord[0]
        sleep 1
      end

      path.shift
    end
  end

  private

  def stop_requested? organisation
    redis = Redis.new
    redis.get("vehicle_broadcast_stop:#{organisation.id}") == "true"
  end

  def interpolate_coords from, to, steps
    from_lon, from_lat = from
    to_lon, to_lat = to

    (0..steps).map do |i|
      t = i.to_f / steps
      [
        from_lon + (t * (to_lon - from_lon)),
        from_lat + (t * (to_lat - from_lat))
      ]
    end
  end

  def get_average_speed segment_id, organisation
    return if segment_id.nil?

    layer = organisation.layers.find_by name: ROAD_NAME
    return unless layer

    @schema = layer.schema
    sql = <<~SQL
      SELECT vit_moy_vl
      FROM #{@schema}.troncons_de_route_features
      WHERE ogc_fid = #{segment_id}
      LIMIT 1
    SQL

    result = execute_sql!(sql).first
    result&.dig("vit_moy_vl")&.to_f
  end
end
