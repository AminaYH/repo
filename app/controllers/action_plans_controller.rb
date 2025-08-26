# frozen_string_literal: true

class ActionPlansController < ApplicationController
  before_action :set_action_plan, only: %i[show edit update destroy]
  before_action :set_local_organisation, only: %i[index new by_scenario]
  before_action :set_action_plans, only: %i[index by_scenario]
  before_action :underscore_params!

  ACTION_TEMPLATES = JSON.parse(File.read(Rails.root.join("config/actions_templates.json").to_s)).freeze
  ACTION_PLAN_TEMPLATES = JSON.parse(File.read(Rails.root.join("config/action_plans_templates.json").to_s)).freeze
  SPEC_ATTRIBUTES = (ACTION_TEMPLATES["fields"].keys.map(&:underscore) + ["title"]).freeze
  # GET /action_plans or /action_plans.json
  def index
    authorize @action_plans
  end

def by_scenario
  authorize @action_plans

  scenario_ids = params[:scenario_id]
  scenario_ids = scenario_ids.split.map(&:to_i) unless number? scenario_ids
  scenarios = @plans_organisation.scenario.where(id: scenario_ids)
  
  model_ids = scenarios.distinct.pluck(:forecastable_model_id)
  filtered_scenario_ids = scenarios.distinct.select(:reference_id, :reference_type, :reference_level).map do |row|
    @plans_organisation.scenario
      .where(reference_type: row.reference_type, reference_id: row.reference_id)
      .where(forecastable_model_id: model_ids)
      .where("COALESCE(reference_level,0) <= ?", row.reference_level)
      .pluck(:id)
  end.flatten

  candidate_plans = @plans_organisation.action_plans
                                      .joins("LEFT JOIN action_plan_triggers ON action_plans.id = action_plan_triggers.action_plan_id")
                                      .joins("LEFT JOIN action_plan_validity_triggers ON action_plans.id = action_plan_validity_triggers.action_plan_id")
                                      .where("action_plan_triggers.layer_id IN (:ids) OR action_plan_validity_triggers.layer_id IN (:ids)", ids: filtered_scenario_ids)
                                      .includes(:triggers, :validity_triggers)
                                      .distinct

  @action_plans = candidate_plans.select do |plan|
    trigger_levels  = plan.triggers.map(&:reference_level).compact
    validity_levels = plan.validity_triggers.map(&:reference_level).compact
    scenarios.any? do |scenario|
      sc_level = scenario.reference_level || 0
      if trigger_levels.any? && validity_levels.any?
        sc_level >= trigger_levels.min && sc_level <= validity_levels.max
      elsif trigger_levels.any?
        sc_level >= trigger_levels.min
      elsif validity_levels.any?
        sc_level <= validity_levels.max
      else
        false
      end
    end
  end

  @show_features = true
  render :index
end


  # GET /action_plans/1 or /action_plans/1.json
  def show
    authorize @action_plan
    @show_features = false
    return unless params[:features]

    @show_features = true
  end

  def plan
    authorize ActionPlan
  end

  # GET /action_plans/new
  def new
    @action_plan = ActionPlan.new
    @action_plan.organisation = @plans_organisation if current_user.superadmin?
    authorize @action_plan
  end

  # GET /action_plans/1/edit
  def edit
    authorize @action_plan
  end

  # POST /action_plans or /action_plans.json
  def create
    @action_plan = ActionPlan.new action_plan_params

    @action_plan.organisation = current_user.organisation unless current_user.superadmin?

    authorize @action_plan

    respond_to do |format|
      if @action_plan.save
        format.json { render :show, status: :created, location: @action_plan }
      else
        format.json { render json: @action_plan.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /action_plans/1 or /action_plans/1.json
  def update
    authorize @action_plan

    respond_to do |format|
      if @action_plan.update action_plan_params
        format.html { redirect_to action_plan_url(@action_plan), notice: "ActionPlan was successfully updated." }
        format.json { render :show, status: :ok, location: @action_plan }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @action_plan.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /action_plans/1 or /action_plans/1.json
  def destroy
    authorize @action_plan
    @action_plan.destroy!

    respond_to do |format|
      format.html { redirect_to action_plans_url, notice: "ActionPlan was successfully destroyed." }
      format.json { head :no_content }
    end
  end

  def templates
    authorize ActionPlan
    respond_to { |format| format.json { render json: ACTION_PLAN_TEMPLATES } }
  end

  def action_templates
    authorize ActionPlan
    respond_to { |format| format.json { render json: ACTION_TEMPLATES } }
  end

  private

  # Use callbacks to share common setup or constraints between actions.
  def set_action_plan
    @action_plan = ActionPlan.find params[:id]
  end

  def set_action_plans
    @action_plans = action_plans.all.order updated_at: :desc
    @action_plans = @action_plans.where(organisation_id: params[:oid]) if params[:oid]
  end

  def set_local_organisation
    return unless current_user.superadmin?

    @plans_organisation = Organisation.find_by id: params[:oid] if params[:oid]
    @organisations = Organisation.all
  end

  def underscore_params!
    params.deep_transform_keys!(&:underscore)
  end

  # Only allow a list of trusted parameters through.
  def action_plan_params
    params.permit(
      :id,
      :oid,
      :derived_from_id,
      :organisation_id,
      :scenario_id,
      :features,
      :name,
      :comment,
      :cost,
      :cost_unit,
      :hazard_limitation,
      :implementation_time,
      :validity_time,
      :reputation_impact,
      :stakes_relation,
      trigger_ids: [],
      validity_trigger_ids: [],
      impacted_features_attributes: %i[
        feature_id
        feature_type
        layer_id
      ],
      actions_attributes: [
        :id,
        :title,
        :position,
        :action_type,
        :_destroy,
        {
          specifications: SPEC_ATTRIBUTES
        },
        {crisis_cells: []}
      ]
    )
  end
end
