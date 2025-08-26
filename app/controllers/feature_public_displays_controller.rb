# frozen_string_literal: true

class FeaturePublicDisplaysController < ApplicationController
  layout "layer_tabs"
  before_action :set_feature_public_display, only: %i[show edit update destroy]
  before_action :set_layer

  # GET /feature_public_displays or /feature_public_displays.json
  def index
    # @feature_public_displays = FeaturePublicDisplay.all
    breadcrumb "Attributs", layer_feature_public_displays_url(@layer)

    @feature_public_displays = @layer.feature_public_displays
    authorize @feature_public_displays
  end

  # GET /feature_public_displays/1 or /feature_public_displays/1.json
  def show
  end

  # GET /feature_public_displays/new
  def new
    @feature_public_display = FeaturePublicDisplay.new
    authorize @feature_public_display
  end

  def sort
    authorize FeaturePublicDisplay
    FeaturePublicDisplay.transaction do
      params[:feature_public_display].each_with_index do |id, index|
        FeaturePublicDisplay.where(id:).update_all(position: index + 1)
      end
    end

    respond_to { |format| format.json { head :ok } }
  end

  # GET /feature_public_displays/1/edit
  def edit
  end

  # POST /feature_public_displays or /feature_public_displays.json
  def create
    @feature_public_display = FeaturePublicDisplay.new({**feature_public_display_params, layer_id: @layer.id})

    respond_to do |format|
      if @feature_public_display.save
        format.html do
          redirect_to feature_public_display_url(@feature_public_display),
                      notice: "Feature public display was successfully created."
        end
        format.json { render :show, status: :created, location: [@layer, @feature_public_display] }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @feature_public_display.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /feature_public_displays/1 or /feature_public_displays/1.json
  def update
    respond_to do |format|
      if @feature_public_display.update feature_public_display_params
        format.html do
          redirect_to feature_public_display_url(@feature_public_display),
                      notice: "Feature public display was successfully updated."
        end
        format.json { render :show, status: :ok, location: [@layer, @feature_public_display] }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @feature_public_display.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /feature_public_displays/1 or /feature_public_displays/1.json
  def destroy
    @feature_public_display.destroy

    respond_to do |format|
      format.html do
        redirect_to layer_feature_public_displays_url(@layer),
                    notice: "Feature public display was successfully destroyed."
      end
      format.json { head :no_content }
    end
  end

  private

  def set_layer
    @layer = Layer.find params[:layer_id]
    authorize @layer
    breadcrumb "Couches", layers_path
    breadcrumb @layer.name, @layer
  end

  # Use callbacks to share common setup or constraints between actions.
  def set_feature_public_display
    @feature_public_display = FeaturePublicDisplay.find params[:id]
  end

  # Only allow a list of trusted parameters through.
  def feature_public_display_params
    params.require(:feature_public_display).permit(
      :attribute_name,
      :position,
      :include_path,
      :column_name,
      :layer_type,
      :public_name,
      :feature_type,
      :null_value,
      :searchable,
      :id
    )
  end
end
