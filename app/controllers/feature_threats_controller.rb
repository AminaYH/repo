# frozen_string_literal: true

class FeatureThreatsController < ApplicationController
  before_action :set_layer, except: %i[pics]
  # before_action :set_feature_threat, only: %i[show update destroy]

  # GET /feature_threats
  # GET /feature_threats.json
  def index
    # @TODO Validate access
    @feature_threats = FeatureThreat.all
    authorize @feature_threats
    scenarios = params[:scenario_id]
    scenarios = scenarios.tr(" ", ",") unless number? scenarios
    @feature_threats = @layer.features.with_threats({scenario_ids: scenarios, geo: params[:geo]})

    render template: "feature_threats/geo_index" if params[:geo]
  end

  def pics
    authorize FeatureThreat
  end

  # GET /feature_threats/
  def show
    authorize @layer
    scenarios = params[:scenario_id]
    scenarios = scenarios.tr(" ", ",") unless number? scenarios
    @feature_threat = @layer.features.with_threats({scenario_ids: scenarios}).find_by(ogc_fid: params[:id])
    render json: {}, status: :ok if @feature_threat.nil?
  end

  private

  def search_params
    params.require :scenario_id
  end

  # Only allow a list of trusted parameters through.
  def feature_threat_params
    params.require(:feature_threat, :layer_id).permit(
      :feature_id,
      :feature_type,
      :reparation_cost,
      :time_for_repair,
      :image_impact,
      :impact,
      :geo
    )
  end

  def set_layer
    @layer = layers.find params[:layer_id]
    breadcrumb "Couches", layers_path
    breadcrumb @layer.name, @layer
    breadcrumb FeatureVariable.model_name.human.pluralize, layer_feature_variables_url(@layer)
  end

end
