# app/controllers/placemark_controller.rb
# frozen_string_literal: true

class PlacemarkController < ApplicationController
  before_action :set_placemark, only: %i[show destroy]
  before_action :set_placemarks, only: %i[index]

  def index
    authorize Placemark
    render json: @placemarks.map { |pm| PlacemarkService.serialize_placemark(pm) }
  end

  def show
    authorize @placemark
    render json: PlacemarkService.serialize_placemark(@placemark)
  end

  def create
    @placemark = PlacemarkService.create_or_find_placemark(
      lat: params[:lat],
      lng: params[:lng],
      document_id: params[:document_id],
      organisation_id: params[:organisation_id],
      user: current_user
    )
    authorize @placemark
    render json: PlacemarkService.serialize_placemark(@placemark), status: :created
  end

  def destroy
    authorize @placemark
    @placemark.destroy!
    head :no_content
  end

  private

  def set_placemark
    @placemark = Placemark.find params[:id]
  end

  def set_placemarks
    @placemarks = @organisation.placemarks.includes :documents
  end
end
