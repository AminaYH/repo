# frozen_string_literal: true

class LayerSourcesController < ApplicationController
  before_action :set_layer_source, only: %i[show edit update destroy]

  # GET /layer_sources
  # GET /layer_sources.json
  def index
    @layer_sources = LayerSource.all
    authorize @layer_sources
  end

  # GET /layer_sources/1
  # GET /layer_sources/1.json
  def show
  end

  # GET /layer_sources/new
  def new
    @layer_source = LayerSource.new
    authorize @layer_source
  end

  # GET /layer_sources/1/edit
  def edit
  end

  # POST /layer_sources
  # POST /layer_sources.json
  def create
    @layer_source = LayerSource.new layer_source_params

    respond_to do |format|
      if @layer_source.save
        format.html { redirect_to @layer_source, notice: "Layer source was successfully created." }
        format.json { render :show, status: :created, location: @layer_source }
      else
        format.html { render :new }
        format.json { render json: @layer_source.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /layer_sources/1
  # PATCH/PUT /layer_sources/1.json
  def update
    respond_to do |format|
      if @layer_source.update layer_source_params
        format.html { redirect_to @layer_source, notice: "Layer source was successfully updated." }
        format.json { render :show, status: :ok, location: @layer_source }
      else
        format.html { render :edit }
        format.json { render json: @layer_source.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /layer_sources/1
  # DELETE /layer_sources/1.json
  def destroy
    @layer_source.destroy
    respond_to do |format|
      format.html { redirect_to layer_sources_url, notice: "Layer source was successfully destroyed." }
      format.json { head :no_content }
    end
  end

  private

  # Use callbacks to share common setup or constraints between actions.
  def set_layer_source
    @layer_source = LayerSource.find params[:id]
    authorize @layer_source
  end

  # Never trust parameters from the scary internet, only allow the white list through.
  def layer_source_params
    params.require(:layer_source).permit(:name, :fields)
  end
end
