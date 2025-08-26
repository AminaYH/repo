class VehicleDestinationService
  include RoutingHelper

  def initialize organisation, params
    @organisation = organisation
    @params = params
  end

  def call
    coords = extract_coordinates @params
    matching_fids = find_matching_fids @organisation, @params
    result = RoutingService.find_path_from_coords(
      @organisation,
      coords[:start_lon],
      coords[:start_lat],
      coords[:end_lon],
      coords[:end_lat],
      matching_fids
    )

    geojson_obj = if result[:geojson].present?
                    JSON.parse result[:geojson]
                  else
                    {type: "LineString", coordinates: []}
                  end

    {
      type: "Feature",
      geometry: geojson_obj
    }
  end
end
