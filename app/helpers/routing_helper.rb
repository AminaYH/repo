module RoutingHelper
  def extract_coordinates params
    {
      start_lon: params[:start_lon].to_f,
      start_lat: params[:start_lat].to_f,
      end_lon: params[:end_lon].to_f,
      end_lat: params[:end_lat].to_f
    }
  end

  def find_matching_fids organisation, params
    layer = organisation.layers.find_by name: "Tronçons de route"
    return [] unless layer

    if params[:bulletin_id].present?
      bulletin = ForecastBulletin.find params[:bulletin_id].to_i
      layer.features
           .with_results(bulletin)
           .where("is_functional = false and value_at = ?", bulletin.issued_at)
           .pluck(:ogc_fid)
    else params[:cenario_ids].present?
         scenario_ids = params[:scenario_ids]
         layer.features.with_threats(scenario_ids: scenario_ids).pluck(:ogc_fid)
    end
  end
end
