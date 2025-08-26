# frozen_string_literal: true

class ForecastBulletinsController < ApplicationController
  before_action :set_forecastable_model, only: %i[show index edit update create new destroy evaluations copy latest]
  before_action :set_forecast_bulletin,
                only: %i[
                  show
                  edit
                  update
                  destroy
                  alternatives
                  evaluations
                  copy
                  feature_results
                  feature_results_by_layer
                  feature_results_by_map
                  feature_results_by_map_and_day
                ]
  before_action :set_layer, only: %i[feature_results_by_layer]
  before_action :set_map, only: %i[feature_results_by_map feature_results_by_map_and_day]

  # GET /forecast_bulletins/latest.json
  def latest
    @forecast_bulletin = @forecastable_model.last_completed if @forecastable_model
    return render json: {}, status: :not_found if @forecast_bulletin.nil?

    authorize @forecast_bulletin, policy_class: ForecastBulletinPolicy

    render :show
  end

  # GET /forecast_bulletins/latest/10.json
  def latest_many
    @forecast_bulletins = forecast_bulletins.order(
      issued_at: "DESC",
      forecast_alternative_id: "DESC"
    ).limit(params[:count])
    authorize @forecast_bulletins

    render :index_minimal
  end

  # GET /forecast_bulletins
  # GET /forecast_bulletins.json
  def index
    @forecast_bulletins = @forecastable_model.forecast_bulletins if @forecastable_model
    if params[:date]
      date = if /^\d{4}-\d{2}-\d{2}/.match?(params[:date])
               (params[:date].to_datetime...params[:date].to_datetime + 1.day - 1.second)
             else
               fail Date::Error
             end
      @forecast_bulletins = @forecast_bulletins.where issued_at: date
    end
    @forecast_bulletins = @forecast_bulletins.order issued_at: "DESC", forecast_alternative_id: "DESC"
    @forecast_bulletins = @forecast_bulletins.includes :result_registerings,
                                                       forecast_alternative: [:forecastable_model]
    authorize @forecast_bulletins

    return render :index if @forecast_bulletins.none?

    respond_to do |format|
      format.html do
        @forecast_bulletins = @forecast_bulletins.page params[:page]
        render :index
      end
      format.json do
        # When JSON is requested, we only return the latest bulletin
        # if params[:date].blank? && @forecastable_model.present?
        #   @forecast_bulletins = @forecastable_model.last_issued_forecast_bulletins.includes(:result_registerings, forecast_alternative: [:forecastable_model])
        # end

        if params[:data_format]
          render "#{params[:data_format]}/forecast_bulletins/index"
        else
          render :index
        end
      end
    end
  rescue ActionView::MissingTemplate
    Rails.logger.warn "Missing template for #{params[:data_format]}"
    render :index
  rescue Date::Error => error
    Rails.logger.warn "Invalid date #{params[:date]}: #{error}"
    raise ActionController::BadRequest,
          I18n.t(
            "invalid_date",
            date: params[:date],
            expected_format: "YYYY-MM-DD[THH:MM:SS]"
          )
  end

  def dates
    page = params[:page]
    @forecast_bulletins = forecast_bulletins
    @forecast_bulletins = @forecastable_model.forecast_bulletins if @forecastable_model
    @forecast_bulletins = @forecast_bulletins.order "issued_at DESC"
    @forecast_bulletins = forecast_bulletins.find(@forecast_bulletins.select("MIN(id) AS id").group(:issued_at).page(page).map(&:id))
    authorize @forecast_bulletins, policy_class: ForecastBulletinPolicy

    render json: @forecast_bulletins
  end

  # GET /forecast_bulletins/1
  # GET /forecast_bulletins/1.json
  def show
    respond_to do |format|
      format.html { render :edit }
      format.json { render :show }
    end
  end

  # GET /forecast_bulletins/new
  def new
    @forecast_bulletin = params[:forecast_bulletin] ? ForecastBulletin.new(forecast_bulletin_params) : ForecastBulletin.new
    authorize @forecast_bulletin
    @forecast_bulletin.forecast_alternative_id ||= @forecastable_model.forecast_alternatives.first&.id
  end

  # GET /forecast_bulletins/1/edit
  def edit
  end

  # POST /forecast_bulletins
  # POST /forecast_bulletins.json
  def create
    @forecast_bulletin = ForecastBulletin.new forecast_bulletin_params
    authorize @forecast_bulletin

    respond_to do |format|
      if @forecast_bulletin.save
        format.html do
          redirect_to forecastable_model_forecast_bulletins_url(@forecastable_model.becomes(ForecastableModel)),
                      notice: t("Forecast bulletin was successfully created.")
        end
        format.json { render :show, status: :created, location: @forecast_bulletin }
      else
        format.html { render :new }
        format.json { render json: @forecast_bulletin.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /forecast_bulletins/1
  # PATCH/PUT /forecast_bulletins/1.json
  def update
    respond_to do |format|
      if @forecast_bulletin.update forecast_bulletin_params
        format.html do
          redirect_to forecastable_model_forecast_bulletins_url(@forecastable_model.becomes(ForecastableModel)),
                      notice: t("Forecast bulletin was successfully updated.")
        end
        format.json { render :show, status: :ok, location: @forecast_bulletin }
      else
        format.html { render :edit }
        format.json { render json: @forecast_bulletin.errors, status: :unprocessable_entity }
      end
    end
  end

  def copy
    @original_forecast_bulletin = @forecast_bulletin
    @forecast_bulletin = @original_forecast_bulletin.dup
    authorize @forecast_bulletin
    @forecast_bulletin.name = @original_forecast_bulletin.name + " (copy)"
    @forecast_bulletin.forecast_values = @original_forecast_bulletin.forecast_values.map(&:dup)
    @forecast_bulletin.forecast_alternative_id = ForecastAlternative.where.not(id: @forecast_bulletin.existing_alternatives.map(&:id)).pluck(:id).last

    if @forecast_bulletin.forecast_alternative_id.nil?
      flash[:error] = t "No forecast alternatives available for this date"
      redirect_to forecastable_model_forecast_bulletins_url(@forecastable_model.becomes(ForecastableModel))
    else
      render :new
    end
  end

  # DELETE /forecast_bulletins/1
  # DELETE /forecast_bulletins/1.json
  def destroy
    @forecast_bulletin.destroy
    respond_to do |format|
      format.html do
        redirect_to forecastable_model_forecast_bulletins_url(@forecastable_model.becomes(ForecastableModel)),
                    notice: t("Forecast bulletin was successfully destroyed.")
      end
      format.json { head :no_content }
    end
  end

  # GET /forecast_bulletins/:id/feature_results.json
  def feature_results
    forecast_issue_date_s = @forecast_bulletin.issued_at.to_s
    results = Rails.cache.fetch "forecast_bulletin_results_#{@forecast_bulletin.id}_#{@forecast_bulletin.last_completed_evaluation.id}",
                                expires_in: 30.days do
      res = {}
      @forecast_bulletin.organisation.layers.where(
        layer_type: [
          LayerType.stake
        ]
      ).find_each do |layer|
        res[layer.id] = layer.features.includes([:layer]).with_results(@forecast_bulletin)
                             .joins("LEFT JOIN feature_result_overrides ON feature_result_overrides.id=feature_results.feature_result_override_id")
                             .select(
                               "feature_results.*, CASE WHEN feature_results.is_functional THEN NULL ELSE value_at-'" +
                                                              forecast_issue_date_s +
                                                              "' END as dys_in, feature_result_overrides.is_functional AS override_functional"
                             ).map do |m|
          {
            feature_id: m.feature_id,
            label: m.label,
            impact: m.details,
            functional: if m.override_functional.nil?
                          m.dys_in.nil? ? nil : (m.dys_in / 3600).to_i
                        else
                          [m.override_functional, (m.dys_in.nil? ? nil : (m.dys_in / 3600).to_i)]
                        end
          }
        end
      end
      res
    end
    render json: results
  end

  # PUT /forecast_bulletins/:id/feature_results.json
  def update_feature_results
    skip_authorization
    @evaluator.save_results! @results, @forecast_bulletin
    render json: {status: :created}
  end

  # GET /forecast_bulletins/:id/layer/:layer_id.json
  def feature_results_by_layer
    render json: layer_results(@layer, @forecast_bulletin)
  end

  # GET /forecast_bulletins/:id/map/:map_id.json
  def feature_results_by_map
    forecast_issue_date_s = @forecast_bulletin.issued_at.to_s
    results = Rails.cache.fetch "forecast_bulletin_impacts_#{@forecast_bulletin.id}_#{@forecast_bulletin.last_completed_evaluation.id}_#{@map.id}",
                                expires_in: 30.days do
      res = {}
      @map.layers.where(layer_type: [LayerType.stake, LayerType.dynamic]).find_each do |layer|
        res[layer.id] = layer.features.with_results(@forecast_bulletin)
                             .joins("LEFT JOIN feature_result_overrides ON feature_result_overrides.id=feature_results.feature_result_override_id")
                             .select(
                               "CASE WHEN feature_results.is_functional THEN NULL ELSE value_at-'" +
                               forecast_issue_date_s +
                               "' END as dys_in, feature_result_overrides.is_functional AS override_functional"
                             ).to_h do |m|
          [
            m.feature_id,
            if m.override_functional.nil?
              m.dys_in.nil? ? nil : (m.dys_in / 3600).to_i
            else
              [m.override_functional, (m.dys_in.nil? ? nil : (m.dys_in / 3600).to_i)]
            end
          ]
        end
      end
      res
    end
    render json: results
  end

  # GET /forecast_bulletins/:id/map_day/:map_id.json
  def feature_results_by_map_and_day
    forecast_issue_date_s = @forecast_bulletin.issued_at.to_s
    results = {}
    @map.layers.each do |layer|
      results[layer.id] = FeatureResult.where(
        estimated_by: @forecast_bulletin,
        feature_type: layer.feature_class_name
      ).left_outer_joins(:override).select(
        "feature_id, CAST(EXTRACT(EPOCH FROM value_at-'" + forecast_issue_date_s + "')/3600/24 as int) as day, feature_results.is_functional as ouverture, feature_result_overrides.is_functional AS override_functional"
      ).to_h { |m| [[m.feature_id, m.day], m.override_functional.nil? ? m.ouverture : [m.override_functional, m.ouverture]] }
    end
    render json: results
  end

  def alternatives
    respond_to do |format|
      format.html do
        @forecast_bulletins = forecast_bulletins.where(
          issued_at: @forecast_bulletin.issued_at,
          forecast_alternatives: {
            forecastable_model: @forecast_bulletin.forecast_alternative.forecastable_model
          }
        )
                                                .joins(:forecast_alternative)
                                                .includes([
                                                  :result_registerings,
                                                  {forecast_alternative: :forecastable_model}
                                                ])
                                                .filter(&:evaluations_complete?)
        render :index
      end
      format.json do
        res = []
        @forecast_bulletin.forecastable_model.forecast_alternatives.each do |a|
          alt_bulletin = a.forecast_bulletins.where(issued_at: @forecast_bulletin.issued_at).first
          res.push(
            {
              id: alt_bulletin.id,
              forecastAlternative: {
                name: a.name,
                issueAt: alt_bulletin.issued_at
              },
              evaluationsCompleted: alt_bulletin.evaluations_complete?,
              evaluationsCompletedAt: alt_bulletin.evaluations_completed_at,
              missingEvaluations: alt_bulletin.missing_evaluations
            }
          )
        end
        render json: res
      end
    end
  end

  def evaluations
    breadcrumb "Evaluations",
               evaluations_forecastable_model_forecast_bulletin_path(@forecastable_model, @forecast_bulletin)
    @layer_feature_evaluators = @forecast_bulletin.layer_feature_evaluators
  end

  private

  def layer_results layer, forecast_bulletin
    forecast_issue_date_s = forecast_bulletin.issued_at.to_s
    layer.features.includes([:layer]).with_results(forecast_bulletin)
         .joins("LEFT JOIN feature_result_overrides ON feature_result_overrides.id=feature_results.feature_result_override_id")
         .select(
           "CASE WHEN feature_results.is_functional THEN NULL ELSE value_at-'" +
                                          forecast_issue_date_s +
                                          "' END as dys_in, feature_result_overrides.is_functional AS override_functional, (SELECT username FROM users WHERE users.id=feature_result_overrides.overridden_by_id) AS overridden_by, feature_result_overrides.created_at AS overridden_at"
         ).filter_map do |m|
      next if m.override_functional.nil? && m.dys_in.nil?

      {
        id: m.feature_id,
        label: m.label,
        commune: m[:commune].nil? ? "" : m.commune,
        layer_id: layer.id,
        impact: m.details,
        criticality: m[:criticality],
        functional: if m.override_functional.nil?
                      m.dys_in.nil? ? nil : (m.dys_in / 3600).to_i
                    else
                      [
                        m.override_functional,
                        (m.dys_in.nil? ? nil : (m.dys_in / 3600).to_i),
                        m.overridden_by,
                        m.overridden_at
                      ]
                    end
      }
    end
  end

  # Use callbacks to share common setup or constraints between actions.
  def set_forecast_bulletin
    @forecast_bulletin = forecast_bulletins.find params[:id]
    @forecastable_model ||= @forecast_bulletin.forecastable_model
    authorize @forecast_bulletin
    breadcrumb @forecast_bulletin.name,
               forecastable_model_forecast_bulletin_path(@forecastable_model, @forecast_bulletin)
  end

  # Only allow a list of trusted parameters through.
  def forecast_bulletin_params
    params.require(:forecast_bulletin).permit(
      :id,
      :layer_id,
      :name,
      :issued_at,
      :forecast_alternative_id,
      forecast_values_attributes: %i[value time_interval feature_id id]
    )
  end

  def set_forecastable_model
    return unless params[:forecastable_model_id]

    @forecastable_model = forecastable_models.find_by id: params[:forecastable_model_id]
    if @forecastable_model.nil?
      @forecast_bulletin = forecast_bulletins.includes([:forecastable_model]).find(params[:id])
      @forecastable_model = @forecast_bulletin.forecast_alternative.forecastable_model
    end
    fail ActiveRecord::RecordNotFound if @forecastable_model.blank?

    authorize @forecastable_model
    breadcrumb :forecastable_models, forecastable_models_path
    breadcrumb @forecastable_model.name,
               forecastable_model_forecast_bulletins_path(@forecastable_model.becomes(ForecastableModel))
  end

  def set_layer
    @layer = Layer.find params[:layer_id]
    authorize @layer
  end

  def set_map
    @map = Map.find params[:map_id]
    authorize @map
  end

  def set_layer
    @layer = Layer.find params[:layer_id]
    authorize @layer
  end

  def set_map
    @map = Map.find params[:map_id]
    authorize @map
  end

  def feature_results_params
    params.require :feature_results
    params.permit(
      feature_results:
            %i[
              feature_id
              is_functional
              value_at
              estimated_by_id
              feature_type
              estimated_by_type
              evaluator_uuid
            ]
    )
  end

  def set_evaluator
    @results = feature_results_params[:feature_results].to_h.values
    evaluator_uuid = @results.filter_map { |result| result.delete(:evaluator_uuid) }
                             .uniq
    fail "Results must come from the same evaluator !" if evaluator_uuid.many?

    @evaluator = LayerFeatureEvaluator.find_by uuid: evaluator_uuid.first
    fail "Evaluator not found !" if @evaluator.nil?
  end
end
