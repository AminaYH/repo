# frozen_string_literal: true

class AssetsController < ApplicationController
  before_action :set_asset, only: %i[show update touch destroy]
  before_action :set_assets, only: %i[index locations search asset_types]
  before_action :underscore_params!

  # GET /assets
  # GET /assets.json
  def index
    authorize @assets
    @assets = @assets.order updated_at: :desc
  end

  # GET /assets/1
  # GET /assets/1.json
  def show
    authorize @asset
  end

  # POST /assets
  # POST /assets.json
  def create
    @asset = Asset.new asset_params
    @asset.organisation = safe_organisation @asset.organisation
    authorize @asset

    if @asset.save
      render :show, status: :created, location: @asset
    else
      render json: @asset.errors, status: :unprocessable_entity
    end
  end

  # POST /assets/batch.json
  def batch
    authorize Asset
    organisation = current_user.organisation
    n_up = 0
    n_create = 0
    batch_params[:data].each do |d|
      existing = organisation.authorized_assets.find_by asset_type: d[:asset_type], identifier: d[:identifier]
      if existing
        asset = Asset.update existing.id, d.except(:location)
        n_up += 1
      else
        asset = Asset.new d.except(:location).deep_merge({organisation:})
        asset.save
        n_create += 1
      end

      Rails.logger.info d[:location]
      loc = match_location d[:location], organisation
      Rails.logger.info loc

      asset.update_columns location_type: loc["type"], location_id: loc["id"] unless loc.nil? # rubocop:disable Rails/SkipsModelValidations
    end
    respond_to { |format| format.json { render json: {created: n_create, updated: n_up}, status: :ok } }
  end

  # PATCH/PUT /assets/1
  # PATCH/PUT /assets/1.json
  def update
    # @asset.organisation = safe_organisation @asset.organisation
    authorize @asset

    if @asset.update asset_params
      render :show, status: :ok, location: @asset
    else
      render json: @asset.errors, status: :unprocessable_entity
    end
  end

  def touch
    authorize @asset

    if @asset.touch # rubocop:disable Rails/SkipsModelValidations
      render :show, status: :ok, location: @asset
    else
      render json: @asset.errors, status: :unprocessable_entity
    end
  end

  # DELETE /assets/1
  # DELETE /assets/1.json
  def destroy
    authorize @asset
    @asset.destroy!
  end

  def search
    authorize Asset
    q = params[:q].gsub "'", "''"
    results = @assets.where("asset_type ILIKE '%#{q}%' OR identifier ILIKE '%#{q}%' OR comment ILIKE '%#{q}%' ")
                     .order(Arel.sql("levenshtein(concat(asset_type,' ',identifier,' ',comment), '#{q}')")).limit(10)
    respond_to { |format| format.json { render json: results } }
  end

  def asset_types
    authorize Asset
    results = @assets.distinct.pluck :asset_type
    respond_to { |format| format.json { render json: results.compact } }
  end

  def locations
    authorize Asset
    results = @assets.all.where.not(location_id: nil).filter_map do |a|
      next unless a.location

      {
        label: a.location.label,
        id: a.location_id,
        layer_id: a.location.layer_id,
        type: a.location_type
      }
    end
    respond_to { |format| format.json { render json: results.compact } }
  end

  private

  def match_location query, organisation
    return unless query

    res = organisation.search_features query, "simple", false
    res[0] if res.length.positive?
  end

  # Use callbacks to share common setup or constraints between actions.
  def set_asset
    @asset = Asset.find params[:id]
  end

  def set_assets
    @assets = @organisation.assets
  end

  # Only allow a list of trusted parameters through.
  def asset_params
    params.permit(
      :q,
      :organisation_id,
      :asset_type,
      :identifier,
      :time_efficient,
      :hazard_limitation,
      :comment,
      :location_id,
      :location_type
    )
  end

  def batch_params
    params.permit :format, data: %i[asset_type identifier location comment]
  end
end
