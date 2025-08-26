# lib/tasks/vehicle_simulation.rake
require "json"

namespace :vehicle do
  desc "Run vehicle simulation"
  task simulate: :environment do
    times = 500_000
    sleep_interval = 2
    watched_vehicles = []
    routes_called = []
    destination_lat = {}
    destination_lon = {}
    last_add_time = 0
    organisation_id = ENV.fetch "ORGANISATION_ID", nil

    start_lat = ENV["START_LAT"]&.to_f
    start_lon = ENV["START_LON"]&.to_f
    end_lat   = ENV["END_LAT"]&.to_f || 49.48403657286106
    end_lon   = ENV["END_LON"]&.to_f || 0.810757198699915

    Signal.trap "INT" do
      cleanup watched_vehicles, destination_lat, destination_lon, routes_called
      exit 0
    end

    def floats_equal? a, b, eps = 1e-6
      return false if a.nil? || b.nil?

      (a.to_f - b.to_f).abs < eps
    end

    def fetch_vehicles organisation_id
      Vehicle.includes(:location)
             .where(organisation_id: organisation_id)
             .select(:id, :location_id, :location_type)
             .map do |v|
        coords = v.location&.center&.split(" ") || []
        {
          "id" => v.id,
          "current_position" => {
            "lat" => v.current_lat,
            "lng" => v.current_lng
          },
          "location" => {
            "lat" => coords[1]&.to_f,
            "lng" => coords[0]&.to_f
          }
        }
      end
    end

    def fetch_route organisation_id, vehicle_id, s_lat, s_lon, e_lat, e_lon
      organisation = Organisation.find organisation_id
      params = {vehicle_id: vehicle_id, start_lat: s_lat, start_lon: s_lon, end_lat: e_lat, end_lon: e_lon}
      service = VehicleRouteService.new organisation, params
      service.call
    rescue StandardError => error
      puts "Error fetching route: #{error.message}"
      {}
    end

    def fetch_position vehicle_id
      vehicle = Vehicle.find_by id: vehicle_id
      return unless vehicle

      {"lat" => vehicle.current_lat, "lng" => vehicle.current_lng}
    end

    vehicles = fetch_vehicles organisation_id
    if vehicles.empty?
      puts "❌ Failed to fetch vehicles. Aborting."
      return
    end

    times.times do |_i|
      if watched_vehicles.empty?
        now = Time.now.to_i
        if now - last_add_time >= 20
          vehicle = vehicles.sample
          vehicle_id = vehicle["id"]
          watched_vehicles = [vehicle_id]
          last_add_time = now

          start_lat = vehicle["location"]["lat"]
          start_lon = vehicle["location"]["lng"]

          route = fetch_route organisation_id, vehicle_id, start_lat, start_lon, end_lat, end_lon
          coords = route.dig "route", "coordinates"
          if coords&.any?
            last_point = coords.last
            destination_lat[vehicle_id] = last_point[1]
            destination_lon[vehicle_id] = last_point[0]
            puts "🧭 Destination set to [#{last_point[1]}, #{last_point[0]}]"
          end

          if route["cost"]
            route["cost"].each { |segment| puts " → Segment ##{segment["id"]}, Cost=#{segment["cost"]}" }
          end

          routes_called << vehicle_id
        end
      end

      watched_vehicles.dup.each do |id|
        pos = fetch_position id
        next if pos.nil?

        lat = pos["lat"]
        lon = pos["lng"]

        next unless floats_equal?(lat, destination_lat[id]) && floats_equal?(lon, destination_lon[id])

        watched_vehicles.delete id
        destination_lat.delete id
        destination_lon.delete id
        routes_called.delete id
      end

      sleep sleep_interval
    end

    def cleanup watched_vehicles, destination_lat, destination_lon, routes_called
      watched_vehicles.clear
      destination_lat.clear
      destination_lon.clear
      routes_called.clear
    end
  end
end
