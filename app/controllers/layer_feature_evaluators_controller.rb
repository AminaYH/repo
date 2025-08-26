# frozen_string_literal: true

class LayerFeatureEvaluatorsController < ApplicationController
  # Disable CSRF protection for the results action
  # because it may be called by a cURL request
  protect_from_forgery except: %i[results]
  before_action :set_forecastable_model, except: %i[results]
  before_action :set_layer_feature_evaluator, only: %i[show edit update destroy]
  before_action :set_forecast_bulletin, only: %i[results]

  # GET /layer_feature_evaluators
  # GET /layer_feature_evaluators.json
  def index
    @layer_feature_evaluators = @forecastable_model.layer_feature_evaluators
    authorize @layer_feature_evaluators
  end

  # GET /layer_feature_evaluators/1
  # GET /layer_feature_evaluators/1.json
  def show
    @result_registerings = @layer_feature_evaluator.result_registerings.page params[:page]
  end

  # GET /layer_feature_evaluators/new
  def new
    @layer_feature_evaluator = LayerFeatureEvaluator.new
    authorize @layer_feature_evaluator.becomes(LayerFeatureEvaluator)
  end

  # GET /layer_feature_evaluators/1/edit
  def edit
  end

  # POST /layer_feature_evaluators
  # POST /layer_feature_evaluators.json
  def create
    @layer_feature_evaluator = LayerFeatureEvaluator.new(
      layer_feature_evaluator_params.merge(forecastable_model: @forecastable_model)
    )
    authorize @layer_feature_evaluator.becomes(LayerFeatureEvaluator)

    respond_to do |format|
      if @layer_feature_evaluator.save
        format.html do
          redirect_to @layer_feature_evaluator, notice: "Layer feature evaluator was successfully created."
        end
        format.json do
          render :show,
                 status: :created,
                 location: forecastable_model_layer_feature_evaluator_path(
                   @forecastable_model,
                   @layer_feature_evaluator
                 )
        end
      else
        format.html { render :new }
        format.json { render json: @layer_feature_evaluator.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /layer_feature_evaluators/1
  # PATCH/PUT /layer_feature_evaluators/1.json
  def update
    respond_to do |format|
      if @layer_feature_evaluator.update layer_feature_evaluator_params
        format.html do
          redirect_to @layer_feature_evaluator, notice: "Layer feature evaluator was successfully updated."
        end
        format.json do
          render :show,
                 status: :ok,
                 location: forecastable_model_layer_feature_evaluator_path(
                   @forecastable_model,
                   @layer_feature_evaluator
                 )
        end
      else
        format.html { render :edit }
        format.json { render json: @layer_feature_evaluator.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /layer_feature_evaluators/1
  # DELETE /layer_feature_evaluators/1.json
  def destroy
    @layer_feature_evaluator.destroy
    respond_to do |format|
      format.html do
        redirect_to forecastable_model_layer_feature_evaluators_url(@forecastable_model),
                    notice: "Layer feature evaluator was successfully destroyed."
      end
      format.json { head :no_content }
    end
  end

  # POST /layer_feature_evaluators/results
  # POST /layer_feature_evaluators/results.json
  # Send data with cURL:
  # curl -X POST -F 'data=@/path/to/file.csv' http://localhost:8080/forecast_bulletins/1/evaluators/1/results.json
  def results
    @layer_feature_evaluator = LayerFeatureEvaluator.find params[:id]
    @forecastable_model = @layer_feature_evaluator.forecastable_model
    authorize @layer_feature_evaluator.becomes(LayerFeatureEvaluator)
    @result_registering = ResultRegistering.new(
      result_data: result_registering_params[:data],
      layer_feature_evaluator: @layer_feature_evaluator,
      forecast_bulletin: @forecast_bulletin
    )
    respond_to do |format|
      if @result_registering.save
        format.json { render @result_registering, status: :created, location: @result_registering }
      else
        format.json { render json: @result_registering.errors, status: :unprocessable_entity }
      end
    end
  rescue ActiveRecord::RecordNotFound
    respond_to do |format|
      format.json { render json: {error: "LayerFeatureEvaluator not found"}, status: :not_found }
    end
  rescue StandardError => error
    Rails.logger.error error
    respond_to { |format| format.json { render json: {errors: error.message}, status: :unprocessable_entity } }
  end

  private

  # Use callbacks to share common setup or constraints between actions.
  def set_forecast_bulletin
    @forecast_bulletin = ForecastBulletin.find params[:forecast_bulletin_id]
  end

  # Use callbacks to share common setup or constraints between actions.
  def set_layer_feature_evaluator
    @layer_feature_evaluator = LayerFeatureEvaluator.find params[:id]
    breadcrumb t(@layer_feature_evaluator.class.to_s),
               forecastable_model_layer_feature_evaluator_path(@forecastable_model, @layer_feature_evaluator)
  end

  def set_forecastable_model
    @forecastable_model = ForecastableModel.find params[:forecastable_model_id]
    authorize @forecastable_model
    breadcrumb t("forecastable_models"), :forecastable_models_path
    breadcrumb @forecastable_model.name, forecastable_model_path(@forecastable_model)
    breadcrumb t("layer_feature_evaluators"), forecastable_model_layer_feature_evaluators_path(@forecastable_model)
  end

  # Only allow a list of trusted parameters through.
  def layer_feature_evaluator_params
    params.require(:layer_feature_evaluator).permit(
      :result_data,
      :type,
      :feature_variable_id,
      config: {},
      feature_variable_attributes:
        %i[
          name
          variable_type
          layer_id
        ]
    )
  end

  # Only allow a list of trusted parameters through.
  def result_registering_params
    params.permit :data
  end
end
