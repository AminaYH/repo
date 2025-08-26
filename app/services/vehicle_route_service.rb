class VehicleRouteService
  include RoutingHelper

  def initialize organisation, params
    @organisation = organisation
    @params = params
  end

  def call
    coords = extract_coordinates @params
    vehicle_id = @params[:vehicle_id]

    result = RoutingService.get_troncon_costs(
      @organisation,
      coords[:start_lon],
      coords[:start_lat],
      coords[:end_lon],
      coords[:end_lat]
    )

    geojson = result[:geojson].present? ? JSON.parse(result[:geojson]) : nil
    coordinates = (geojson&.dig("coordinates") || []).reverse
    costs = result[:cost].reverse.map { |c| {id: c[:id].to_i, cost: c[:cost].to_f} }

    VehicleBroadcastJob.perform_later @organisation, vehicle_id, coordinates.to_json, costs.to_json

    {
      route: geojson,
      cost: costs
    }
  end
end
