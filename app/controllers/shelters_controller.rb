# frozen_string_literal: true

class SheltersController < ApplicationController
  before_action :set_shelter, only: %i[show update touch destroy]
  before_action :set_shelters, only: %i[index]
  before_action :underscore_params!

  # GET /shelters
  # GET /shelters.json
  def index
    authorize @shelters
  end

  # GET /shelters/1
  # GET /shelters/1.json
  def show
    authorize @shelter
  end

  # POST /shelters
  # POST /shelters.json
  def create
    @shelter = Shelter.new shelter_params
    @shelter.organisation = safe_organisation @shelter.organisation
    authorize @shelter

    if @shelter.save
      render :show, status: :created, location: @shelter
    else
      render json: @shelter.errors, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /shelters/1
  # PATCH/PUT /shelters/1.json
  def update
    authorize @shelter

    if @shelter.update shelter_params
      render :show, status: :ok, location: @shelter
    else
      render json: @shelter.errors, status: :unprocessable_entity
    end
  end

  def touch
    authorize @shelter

    if @shelter.touch # rubocop:disable Rails/SkipsModelValidations
      render :show, status: :ok, location: @shelter
    else
      render json: @shelter.errors, status: :unprocessable_entity
    end
  end

  # DELETE /shelters/1
  # DELETE /shelters/1.json
  def destroy
    authorize @shelter
    @shelter.destroy!
  end

  private

  # Use callbacks to share common setup or constraints between actions.
  def set_shelter
    @shelter = Shelter.find params[:id]
  end

  def set_shelters
    @shelters = @organisation.shelters
  end

  # Only allow a list of trusted parameters through.
  def shelter_params
    params.permit(
      :organisation_id,
      :location_id,
      :location_type,
      :accommodation_capacity,
      :accommodation_filling,
      :meal_capacity,
      :meal_filling,
      :food_reserve,
      :water_reserve,
      :hazard_limitation,
      :location_type,
      :time_efficient,
      :hazard_limitation,
      :season_from_doy,
      :season_to_doy,
      :comment,
      facilities: %i[name number],
      services: []
    )
  end
end
