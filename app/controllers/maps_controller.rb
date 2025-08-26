# frozen_string_literal: true

class MapsController < ApplicationController
  before_action :set_map,
                only: %i[
                  edit
                  update
                  destroy
                  show
                  public
                  show_public
                  create_public
                  edit_public
                  organisation
                  legend
                  stations
                ]
  before_action :disable_cors_for_view, only: %i[public_asset public_layer public_layer_capabilities public_weather]
  skip_before_action :authenticate_user!, only: %i[public_asset public_layer public_layer_capabilities public_weather]
  skip_after_action :verify_authorized, only: %i[public_asset public_layer public_layer_capabilities public_weather]
  protect_from_forgery except: %i[public_asset public_layer public_layer_capabilities public_weather]

  # GET /maps
  # GET /maps.json
  def index
    @maps = maps.includes(:layers).all
    authorize @maps
  end

  # GET /maps/1
  # GET /maps/1.json
  def show
    authorize @map
    current_user.default_map = @map
    current_user.save

    organisation = @map.organisation
    organisation = organisation.parent if organisation.parent
    @forecastableModelId = organisation.forecastable_models.first.id if organisation.forecastable_models.present?
    respond_to do |format|
      format.json
      format.html
    end
  end

  # GET /maps/example.json
  def example
    @maps = maps.includes(:layers).all
    authorize @maps

    file = File.read "/app/db/demo_data/IGN-style.json"
    # data_hash = JSON.parse(file)

    render json: file
  end

  def organisation
    authorize @map

    render json: @map.organisation_id
  end

  def legend
    authorize @map

    legend_entries = []
    stakes = @map.layers.stake
    legend_entries += stakes.where.not(groupped_in: [nil, ""]).distinct.pluck(:groupped_in).map do |gp|
      {
        name: gp,
        children: stakes.where(groupped_in: gp).map { |l| serialize_legend_layer l },
        visible: if stakes.where(groupped_in: gp).all?(&:is_visible_by_default)
                   true
                 else
                   stakes.where(groupped_in: gp).none?(&:is_visible_by_default) ? false : nil
                 end
      }
    end

    legend_entries += stakes.where(groupped_in: [nil, ""]).map { |l| serialize_legend_layer l }

    respond_to { |format| format.json { render json: legend_entries } }
  end

  def stations
    authorize @map
    stations = @map.layers.provider.first.features.map do |ft|
      {id: ft.id, layer_id: ft.layer_id, label: ft.lbstationh, type: ft.typstation}
    end
    respond_to { |format| format.json { render json: stations } }
  end

  # GET /maps/new
  def new
    @map = Map.new
    authorize @map
  end

  # GET /maps/1/edit
  def edit
  end

  # GET /maps/1/public
  def public
  end

  def default
    unless current_user.default_map
      current_user.default_map = current_user.maps.first || current_user.organisation.maps.first
      current_user.save
    end

    @map = current_user.default_map

    if @map.nil?
      authorize current_user
      redirect_to "/users/"
    else
      authorize @map
      if current_user.superadmin?
        redirect_to @map
      else
        redirect_to "/maps/#{@map.slug}"
      end
    end
  end

  # POST /maps
  # POST /maps.json
  def create
    @map = Map.new map_params
    @map.organisation = current_user.organisation
    authorize @map

    respond_to do |format|
      if @map.save
        format.html { redirect_to @map, notice: "Map was successfully created." }
        format.json { render :show, status: :created, location: @map }
      else
        format.html { render :new }
        format.json { render json: @map.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /maps/1
  # PATCH/PUT /maps/1.json
  def update
    respond_to do |format|
      if @map.update map_params
        format.html { redirect_to @map, notice: "Map was successfully updated." }
        format.json { render :show, status: :ok, location: @map }
      else
        format.html { render :edit }
        format.json { render json: @map.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /maps/1
  # DELETE /maps/1.json
  def destroy
    @map.destroy
    respond_to do |format|
      format.html { redirect_to maps_url, notice: "Map was successfully destroyed." }
      format.json { head :no_content }
    end
  end

  def show_public
    @public_map = @map.public_maps.find_by uuid: public_create_params[:uuid]
    authorize @map
    respond_to do |format|
      format.json { render json: @public_map.as_json(except: %i[style js css]), status: :ok }
      format.html { render :public }
    end
  end

  def create_public
    public_map = PublicMap.new public_create_params
    authorize @map
    public_map.map = @map
    public_map.server = "#{request.protocol}#{request.host_with_port}"
    respond_to do |format|
      if public_map.save
        format.json { render json: public_map.uuid, status: :created }
      else
        format.json { render json: public_map.errors, status: :unprocessable_entity }
      end
    end
  end

  def edit_public
    public_map = @map.public_maps.find_by uuid: public_create_params[:uuid]
    authorize @map
    public_map.server = "#{request.protocol}#{request.host_with_port}"
    respond_to do |format|
      if public_map.update public_create_params
        format.json { render json: public_map.uuid, status: :created }
      else
        format.json { render json: public_map.errors, status: :unprocessable_entity }
      end
    end
  end

  def public_asset
    public_map = PublicMap.find_by uuid: params[:uuid]
    if public_map && public_map.enabled
      respond_to do |format|
        format.js { render body: public_map.js, content_type: "application/javascript", status: :ok }
        format.css { render body: public_map.css, content_type: "text/css", status: :ok }
      end
    else
      render_404
    end
  end

  def public_layer
    public_map = PublicMap.find_by uuid: params[:uuid]
    if public_map && public_map.enabled && public_map.layers.include?(params[:layer])
      url = "#{Settings.tegola_url}/maps/#{params[:layer]}/#{params[:z]}/#{params[:x]}/#{params[:y]}.pbf"
      response = RestClient.get url
      render body: response.body, content_type: "application/vnd.mapbox-vector-tile", status: :ok
    else
      render_404
    end
  end

  def public_layer_capabilities
    public_map = PublicMap.find_by uuid: params[:uuid]

    if public_map && public_map.enabled && public_map.layers.include?(params[:layer])
      url = "#{Settings.tegola_url}/capabilities/#{params[:layer]}.json"
      response = RestClient.get url
      render body: response.body, content_type: "application/json", status: :ok
    else
      render_404
    end
  end

  def public_weather
    public_map = PublicMap.find_by uuid: params[:uuid]

    if public_map && public_map.enabled
      @layer = public_map.map.organisation.layers.find params[:layer]
      lon_lat = execute_sql! "SELECT St_AsText(ST_Transform(wkb_geometry, 4326)) AS lon_lat FROM #{@layer.sql_table_with_schema} WHERE ogc_fid=#{params[:id]}"
      lon_lat = lon_lat[0]["lon_lat"].split("(").last.split(")").first.split
      ret = OpenmeteoService.get_daily_weather lon_lat[1], lon_lat[0]

      render json: ret, content_type: "application/json", status: :ok
    else
      render_404
    end
  end

  private

  # Use callbacks to share common setup or constraints between actions.
  def set_map
    @map = if params[:id].to_i.zero?
             maps.find_by slug: params[:id]
           else
             maps.find params[:id]
           end

    authorize @map
  end

  # Never trust parameters from the scary internet, only allow the white list through.
  def map_params
    params.require(:map).permit(
      :name,
      :longitude,
      :latitude,
      :default_zoom,
      :show_resources_on_map,
      layer_ids: [],
      user_ids: []
    )
  end

  def public_params
    params.require(:uuid).permit(:layer, :x, :y, :z, :lat, :lon)
  end

  def public_create_params
    params.permit :uuid, :enabled, :lat, :lon, :zoom, :height, :width, :background, layers: [], style: {}
  end

  def serialize_legend_layer layer
    children = if layer.group_options.present?
                 layer.group_options.map do |gp|
                   {name: gp["name"], filter: gp["filter"], visible: layer.is_visible_by_default}
                 end
               else
                 []
               end
    {
      name: layer.name,
      id: layer.id,
      visible: layer.is_visible_by_default,
      parentId: layer.original_layer_id,
      children:
    }
  end

  def disable_cors_for_view
    headers["Access-Control-Allow-Origin"] = "*"
    headers["Access-Control-Allow-Methods"] = "GET, OPTIONS"
    headers["Access-Control-Request-Method"] = "*"
    headers["Access-Control-Allow-Headers"] = "Origin, X-Requested-With, Content-Type, Accept, Authorization"
    headers.delete "referrer-policy"
    headers.delete "X-Frame-Options"
    headers.delete "X-Permitted-Cross-Domain-Policies"
  end
end
