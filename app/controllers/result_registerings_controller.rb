# frozen_string_literal: true

class ResultRegisteringsController < ApplicationController
  after_action :verify_authorized # , except: :upload
  protect_from_forgery # except: %i[upload]
  protect_from_forgery with: :null_session # , except: %i[upload]
  before_action :authenticate_user! # , except: %i[upload]

  before_action :set_forecastable_model, if: -> { params[:forecastable_model_id].present? }
  before_action :set_layer_feature_evaluator, if: -> { params[:layer_feature_evaluator_id].present? }
  before_action :set_result_registering, only: %i[show edit destroy] # update

  def index
    @result_registerings = ResultRegistering.where(layer_feature_evaluator: @layer_feature_evaluator).page params[:page]
    authorize @result_registerings
  end

  def new
    @result_registering = ResultRegistering.new layer_feature_evaluator: @layer_feature_evaluator
  end

  # POST /forecast_bulletins
  # POST /forecast_bulletins.json
  def create
    @result_registering = ResultRegistering.new(
      result_registering_params[:result_registering].merge(
        layer_feature_evaluator: @layer_feature_evaluator
      )
    )
    authorize @result_registering

    respond_to do |format|
      if @result_registering.save
        format.html do
          redirect_to forecastable_model_layer_feature_evaluator_result_registering_url(
            @forecastable_model.becomes(ForecastableModel),
            @result_registering.layer_feature_evaluator,
            @result_registering
          ),
                      notice: t("result_registering_created")
        end
        format.json do
          render :show,
                 status: :created,
                 location: [
                   @forecastable_model.becomes(ForecastableModel),
                   @forecast_bulletin,
                   @result_registering
                 ]
        end
      else
        format.html { render :new }
        format.json { render json: @forecast_bulletin.errors, status: :unprocessable_entity }
      end
    end
  end

  # GET /result_registerings/1
  # GET /result_registerings/1.json
  def show
    q_param = params[:q]
    page = params[:page]
    @q = ResultRegisteringLog.joins(:result_registering).where(result_registering: @result_registering).ransack q_param
    @result_registering_logs = @q.result.page page
  end

  def destroy
    respond_to do |format|
      if @result_registering.destroy
        format.html do
          redirect_to forecastable_model_layer_feature_evaluator_path(
            @result_registering.layer_feature_evaluator.forecastable_model,
            @result_registering.layer_feature_evaluator
          ),
                      notice: t("result_registering_destroyed")
        end
        format.json { head :no_content }
      else
        format.html do
          redirect_to forecastable_model_layer_feature_evaluator_path(
            @result_registering.layer_feature_evaluator.forecastable_model,
            @result_registering.layer_feature_evaluator
          ),
                      alert: @result_registering.errors.full_messages
        end
        format.json { render json: @result_registering.errors, status: :unprocessable_entity }
      end
    end
  end

  private

  def set_forecastable_model
    @forecastable_model = ForecastableModel.find(params[:forecastable_model_id]).becomes(ForecastableModel)
  end

  def authorize_and_breadcrumb_forecastable_model
    authorize @forecastable_model
    breadcrumb t("forecastable_models"), :forecastable_models_path
    breadcrumb @forecastable_model.name, forecastable_model_path(@forecastable_model)
  end

  def set_layer_feature_evaluator
    @layer_feature_evaluator = LayerFeatureEvaluator.find params[:layer_feature_evaluator_id]
    authorize_and_breadcrumb_layer_feature_evaluator
  end

  def authorize_and_breadcrumb_layer_feature_evaluator
    breadcrumb t("layer_feature_evaluators"), forecastable_model_layer_feature_evaluators_path(@forecastable_model)
    breadcrumb t(@layer_feature_evaluator.class.to_s),
               forecastable_model_layer_feature_evaluator_path(
                 @forecastable_model,
                 @layer_feature_evaluator
               )
    authorize @layer_feature_evaluator.becomes(LayerFeatureEvaluator)
  end

  def set_result_registering
    @result_registering = ResultRegistering.joins(
      :forecast_bulletin,
      layer_feature_evaluator:
      :forecastable_model
    ).find(params[:id])
    if @forecastable_model.nil?
      @forecastable_model = @result_registering.layer_feature_evaluator.forecastable_model
      authorize_and_breadcrumb_forecastable_model
    end

    if @layer_feature_evaluator.nil?
      @layer_feature_evaluator = @result_registering.layer_feature_evaluator
      authorize_and_breadcrumb_layer_feature_evaluator
    end

    authorize @result_registering
    breadcrumb "##{@result_registering.id}",
               forecastable_model_layer_feature_evaluator_result_registering_url(
                 @forecastable_model,
                 @layer_feature_evaluator,
                 @result_registering
               )
  end

  def result_registering_params
    params.require :result_registering
    params.permit result_registering: %i[forecast_bulletin_id layer_feature_evaluator_id result_data]
  end
end
