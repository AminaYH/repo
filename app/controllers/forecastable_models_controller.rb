# frozen_string_literal: true

# Controller for Forecastable Models
class ForecastableModelsController < ApplicationController
  breadcrumb "forecastable_models", :forecastable_models
  before_action :set_forecastable_model, only: %i[show edit update destroy evaluators purge]
  before_action :set_forecastable_models, only: %i[index]

  # GET /forecastable_models
  # GET /forecastable_models.json
  def index
    # @forecastable_models = forecastable_models.includes([:forecast_alternatives]).all
    authorize ForecastableModel
  end

  def editor
    breadcrumb t("visual_editor"), :editor_forecastable_models
    authorize ForecastableModel
  end

  # GET /forecastable_models/1
  # GET /forecastable_models/1.json
  def show
    respond_to do |format|
      format.html { redirect_to edit_forecastable_model_path(@forecastable_model) }
      format.json { render :show, status: :ok, location: @forecastable_model }
    end
  end

  # GET /forecastable_models/new
  def new
    @forecastable_model = ForecastableModel.new
    @organisations = Organisation.all if superadmin?
    authorize @forecastable_model
    breadcrumb "new", :new_forecastable_model
  end

  # GET /forecastable_models/1/edit
  def edit
    @organisations = Organisation.all if superadmin?
  end

  # POST /forecastable_models
  # POST /forecastable_models.json
  def create
    forecastable_model_params = format_interval format_painting forecastable_model_params
    @forecastable_model = ForecastableModel.new forecastable_model_params
    @forecastable_model.organisation_id = current_user.organisation.id unless @forecastable_model.organisation_id
    @forecastable_model.attribute_name = "Custom" unless @forecastable_model.attribute_name
    authorize @forecastable_model
    respond_to do |format|
      if @forecastable_model.save
        format.html { redirect_to @forecastable_model, notice: "Forecastable model was successfully created." }
        format.json { render :show, status: :created, location: forecastable_model_path(@forecastable_model) }
      else
        format.html { render :new }
        format.json { render json: @forecastable_model.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /forecastable_models/1
  # PATCH/PUT /forecastable_models/1.json
  def update
    respond_to do |format|
      if @forecastable_model.update forecastable_model_params
        format.html { redirect_to @forecastable_model, notice: "Forecastable model was successfully updated." }
        format.json { render :show, status: :ok, location: forecastable_model_path(@forecastable_model) }
      else
        format.html { render :edit }
        format.json { render json: @forecastable_model.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /forecastable_models/1
  # DELETE /forecastable_models/1.json
  def destroy
    @forecastable_model.destroy
    respond_to do |format|
      format.html { redirect_to forecastable_models_url, notice: "Forecastable model was successfully destroyed." }
      format.json { head :no_content }
    end
  end

  # Layer feature classes that are not already forecasted
  def available
    @forecastables = layers.forecastable.map(&:feature_class).map(&:name)
    authorize ForecastableModel
    respond_to { |format| format.json { render json: @forecastables } }
  end

  # GET /forecastable_models/1/evaluators
  # GET /forecastable_models/1/evaluators.json
  # Returns the available evaluators for a forecastable model
  def evaluators
    authorize LayerFeatureEvaluator
    respond_to do |format|
      format.json { render json: LayerFeatureEvaluator.available_as_json(@forecastable_model) }
    end
  end

  # PUT /forecastable_models/1/purge
  # Purges old data from a forecastable model's evaluators
  def purge
    authorize @forecastable_model
    PurgeOldResultDataJob.perform_later @forecastable_model, 1.month
    redirect_to forecastable_model_layer_feature_evaluators_path(@forecastable_model),
                notice: "Purge old result data job was successfully enqueued."
  end

  private

  # Use callbacks to share common setup or constraints between actions.
  def set_forecastable_model
    @forecastable_model = forecastable_models.find(params[:id]).becomes(ForecastableModel)
    authorize @forecastable_model
    breadcrumb @forecastable_model.name, @forecastable_model
  end

  def set_forecastable_models
    @forecastable_models = forecastable_models
  end

  # Only allow a list of trusted parameters through.
  def forecastable_model_params
    params.require(:forecastable_model).deep_transform_keys!(&:underscore)
          .permit(:organisation_id,
                  :forecasted_type,
                  :name,
                  :attribute_name,
                  :interval_type,
                  :str_paint,
                  range_intervals: {},
                  time_intervals: %i[from to color],
                  display_intervals: %i[from to color],
                  forecast_alternatives_attributes: %i[
                    id name _destroy
                  ],
                  forecastable_model_entries_attributes: %i[
                    id name _destroy
                  ])
  end

  def format_painting forecastable_model_params
    Rails.logger.info forecastable_model_params

    new_model_params = forecastable_model_params
    unless forecastable_model_params[:str_paint].nil?
      str_paint = forecastable_model_params[:str_paint]
      layer_paint = ActiveSupport::JSON.decode str_paint
      new_model_params = forecastable_model_params.merge({layer_paint:})
      new_model_params.delete :str_paint
    end
    new_model_params.except "str_paint"
  end

  def format_interval forecastable_model_params
    new_model_params = forecastable_model_params
    unless forecastable_model_params[:range_interval].nil? && !model_params[:time_interval].nil?
      range = forecastable_model_params[:range_interval]
      new_model_params[:time_interval] = (range[:from]..range[:to]).step(range[:step]).map do |r|
        TimeInterval(from: r, to: r + range[:step])
      end
      new_model_params.delete :range_interval
    end
    new_model_params.except "range_interval"
  end
end
