# frozen_string_literal: true

class VehiclesController < ApplicationController
  before_action :set_vehicle, only: %i[show update touch destroy destination]
  before_action :set_vehicles, only: %i[index]
  before_action :underscore_params!
  # GET /vehicles
  # GET /vehicles.json
  def index
    authorize @vehicles
  end

  # GET /vehicles/1
  # GET /vehicles/1.json
  def show
    authorize @vehicle
  end

  # POST /vehicles
  # POST /vehicles.json
  def create
    @vehicle = Vehicle.new vehicle_params
    @vehicle.organisation = safe_organisation @vehicle.organisation
    authorize @vehicle

    if @vehicle.save
      render :show, status: :created, location: @vehicle
    else
      render json: @vehicle.errors, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /vehicles/1
  # PATCH/PUT /vehicles/1.json
  def update
    authorize @vehicle

    if @vehicle.update vehicle_params
      render :show, status: :ok, location: @vehicle
    else
      render json: @vehicle.errors, status: :unprocessable_entity
    end
  end

  def touch
    authorize @vehicle

    if @vehicle.touch # rubocop:disable Rails/SkipsModelValidations
      render :show, status: :ok, location: @vehicle
    else
      render json: @vehicle.errors, status: :unprocessable_entity
    end
  end

  # DELETE /vehicles/1
  # DELETE /vehicles/1.json
  def destroy
    authorize @vehicle
    @vehicle.destroy!
  end

  def destination
    @organisation = @vehicle.organisation
    authorize @vehicle
    result = VehicleDestinationService.new(@organisation, params).call
    render json: result
  end

  # Use callbacks to share common setup or constraints between actions.
  def set_vehicle
    @vehicle = Vehicle.find params[:id]
  end

  def set_vehicles
    @vehicles = @organisation.vehicles
  end

  # Only allow a list of trusted parameters through.
  def vehicle_params
    params.permit(
      :location_id,
      :location_type,
      :name,
      :fuel,
      :range,
      :hazard_limitation,
      :plate_number,
      :passengers,
      :license_required,
      :comment,
      :organisation_id,
      localisation_attributes: %i[latitude longitude id _destroy]
    )
  end
end
