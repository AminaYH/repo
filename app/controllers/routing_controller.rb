# frozen_string_literal: true

class RoutingController < ApplicationController
  before_action :set_organisation

  def start_demo
    authorize @organisation
    DemoRoutingService.start_demo @organisation
    render json: {message: "Demo started successfully", demo_running: true}, status: :ok
  end

  def stop_demo
    authorize @organisation
    DemoRoutingService.stop_demo @organisation
    render json: {message: "Demo stopped", demo_running: false}
  end

  def routes
    authorize @organisation
    result = VehicleRouteService.new(@organisation, params).call
    render json: result
  end

  private

  def set_organisation
    @organisation = Organisation.find params[:id]
  end
end
