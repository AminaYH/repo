# frozen_string_literal: true

class LayersController < ApplicationController
  breadcrumb "Couches", :layers_url
  before_action :set_layer,
                except: %I[
                  index
                  new
                  create
                  new_import
                  imported
                  stakes
                  scenarios
                  create_scenario
                  references
                  features_by_ids
                  icon
                  icons
                ]
  before_action :set_layers, only: %I[index stakes scenarios references imported]
  # GET /layers
  # GET /layers.json
  def index
    @layers = @layers.includes(
      %i[
        layer_source
      ]
    ).where.not(layer_type: LayerType.scenario)
                     .order({organisation_id: :asc, name: :asc})
    authorize @layers
  end

  # GET /layers_imported
  # GET /layers_imported.json
  def imported
    @layers = @layers.imported.where.not layer_type_id: LayerType.scenario.id
    authorize @layers
    respond_to { |format| format.json { render json: @layers } }
  end

  # GET /stakes.json
  def stakes
    @layers = @layers.stake
    authorize @layers

    return unless params[:children]

    @layers = @layers.map do |l|
      [{id: l.id, name: l.name, layerId: l.id}] + (if l.group_options
                                                     l.group_options.each_with_index.map do |o, idx|
                                                       {
                                                         id: l.id.to_s + "-sub-" + idx.to_s,
                                                         name: o["name"],
                                                         layer_id: l.id
                                                       }
                                                     end
                                                   else
                                                     []
                                                   end)
    end.flatten
    respond_to { |format| format.json { render json: @layers } }

    # respond_to { |format| format.json { render json: @layers } }
  end

  # GET /scenarios.json
  def scenarios
    @layers = current_user.organisation.parent.layers if current_user.organisation.parent
    @layers = @organisation.parent.layers if @organisation && @organisation.parent
    @layers = @layers.scenario.includes([:original_layer]).order(%i[reference_id reference_level feature_type])
    @layers = @layers.where(forecastable_model_id: params[:forecastable_model_id]) if params[:forecastable_model_id]
    authorize @layers
    respond_to do |format|
      format.html { render :index, mode: "scenario" }
      format.json { render "layers/scenarios", layers: @layers }
    end
  end

  # GET /references.json
  def references
    @layers = @layers.provider.includes([:original_layer]).order :feature_type
    authorize @layers
    # respond_to { |format| format.json { render json: @layers } }
  end

  def export
    @layer = layers.find params[:id]
    authorize @layer
    export_file = nil
    respond_to do |format|
      format.geojson do
        export_file = @layer.export "geojson"
        send_file export_file
      end

      format.shp do
        export_file = @layer.export "shp"
        send_file export_file
      end
    end
  end

  # GET /layers/1
  # GET /layers/1.json
  def show
  end

  # GET /layers/new
  def new
    breadcrumb "Nouvelle couche", :new_layer_url
    @layer = Layer.new
    @organisations = Organisation.all if superadmin?
    @geometry_types = Layer::VALID_GEOMETRY_TYPES
    authorize @layer
  end

  def new_import
    new
    @layer.is_imported = true
  end

  # GET /layers/1/edit
  def edit
    breadcrumb "Édition", [:edit, @layer]
    @organisations = Organisation.all if superadmin?
    @geometry_types = Layer::VALID_GEOMETRY_TYPES if superadmin?
    render layout: "layer_tabs"
  end

  def advanced_edit
    edit
  end

  # POST /layers
  # POST /layers.json
  def create
    new_layer_params = format_filter format_painting layer_params
    @layer = Layer.new new_layer_params
    authorize @layer

    Rails.logger.info "Creating #{@layer.shapefile}"
    @layer.organisation = if @layer.organisation_id
                            Organisation.find @layer.organisation_id
                          else
                            current_user.organisation
                          end
    @layer.geometry_type = "symbol" unless @layer.geometry_type

    @layer.schema = @layer.organisation.workspace
    @layer.workspace = @layer.organisation.workspace

    respond_to do |format|
      if @layer.save
        # Wait for layer to be ready or json generation crashes
        # sleep 1.second while @layer.is_imported? && !@layer.ready?

        format.html { redirect_to @layer, notice: t("layer_created_successfuly") }
        format.json { render json: @layer.id, status: :created, location: @layer }
      else
        format.html { render @layer.is_imported? ? :new_import : :new }
        format.json { render json: @layer.errors, status: :unprocessable_entity }
      end
    end
  end

  def create_scenario
    @scenario = @organisation.scenario.new scenario_params.merge(layer_type: LayerType.scenario)
    authorize @scenario
    respond_to do |format|
      if @scenario.save
        format.html { redirect_to @scenario, notice: t("layer_created_successfuly") }
        format.json { render "layers/scenario", status: :created }
      else
        format.html { render @scenario.is_imported? ? :new_import : :new }
        format.json { render json: @scenario.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /layers/1
  # PATCH/PUT /layers/1.json
  def update
    new_layer_params = format_filter format_painting layer_params

    respond_to do |format|
      if @layer.update new_layer_params
        format.html { redirect_to @layer, notice: t("layer_updated_successfuly") }
        format.json { render :show, status: :ok, location: @layer }
      else
        flash[:error] = @layer.errors.full_messages.join ", "
        format.html { render :edit }
        format.json { render json: @layer.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /layers/1
  # DELETE /layers/1.json
  def destroy
    @layer.destroy

    respond_to do |format|
      format.html { redirect_to layers_url(oid: @layer.organisation.id), notice: t("layer_destroyed_successfuly") }
      format.json { head :no_content }
    end
  end

  def associations
    updated = @layer.feature_class
                    .where(association_params[:where])
                    .update_all(gauging_station_id: association_params[:gauging_station_id])
    respond_to { |format| format.json { render json: {updated:} } }
  end

  def states
    f = %i[geom_final wkb_geometry id layer_id gauging_station_id].map(&:to_s)
    @feature_class = @layer.feature_class
    page = search_params[:page] || 0
    per_page = search_params[:per_page]
    group_by = search_params[:group_by] || []
    attributes = @layer.feature_class.attribute_names - f

    @feature_definition = @feature_class.attribute_js_types attributes

    q = JSON.parse(search_params[:q] || "{}").symbolize_keys
    order = q.delete(:s) || []

    if group_by.present?
      attributes = attributes.sort do |a, b|
        a_grouped = group_by.index { |g| g == a } || 9
        b_grouped = group_by.index { |g| g == b } || 9

        result = a_grouped <=> b_grouped
        if result.zero?
          a_list = attributes.index { |g| g == a }
          b_list = attributes.index { |g| g == b }
          a_list <=> b_list
        else
          result
        end
      end.map do |attr|
        group_by.include?(attr) ? attr : "CAST (COUNT(DISTINCT #{attr}) AS INTEGER) AS #{attr}"
      end
    end

    query = @feature_class.ransack(q).result(distinct: true).select(attributes).group(group_by)

    (order || []).map(&:symbolize_keys)
                 .each_with_index do |attr_order, index|
      if group_by.any? && !group_by.include?(attr_order[:id])
        k = "#{attr_order[:id]} #{attr_order[:desc] ? :desc : :asc}"
      else
        k = {}
        k[attr_order[:id]] = attr_order[:desc] ? :desc : :asc
      end
      query = index.zero? ? query.reorder(k) : query.order(k)
    end

    order << @layer.feature_class.primary_key if order.empty? && group_by.empty?

    @features = query.page(page).per_page(per_page)
    respond_to do |format|
      format.html { render layout: "layer_tabs" }
      format.json do
        render json: {
          data: @features,
          total_pages: @features.total_pages,
          current_page: @features.current_page,
          per_page: @features.limit_value
        }
      end
    end
  end

  def update_features
    # attributes = update_features_params[:values].keys.map(&:to_sym) + [:id]
    finder = {}
    finder[@layer.feature_class.primary_key] = update_features_params[:ids]
    @layer.feature_class
          .where(finder) # .select(attributes)
          .all
          .find_each do |feature|
            feature.update update_features_params[:values]
          end
  end

  def update_status
    @layer = layers.find params[:layer_id]
    authorize @layer
    feature = @layer.feature_class.find update_status_params[:id]
    issued_at = ForecastBulletin.find(update_status_params[:forecast_bulletin_id]).issued_at
    is_functional = update_status_params[:is_functional]
    forecast_bulletins = ForecastBulletin.where(issued_at:)

    forecast_bulletins.each do |b|
      feature_result = FeatureResult.find_by(
        feature:,
        estimated_by: b,
        result_registering: b.last_completed_evaluation,
        evaluated_by_type: b.layer_feature_evaluators.last.type,
        evaluated_by_id: b.layer_feature_evaluators.last.id
      )
      feature_result ||= FeatureResult.create!(
        feature:,
        estimated_by: b,
        result_registering: b.last_completed_evaluation,
        evaluated_by_type: b.layer_feature_evaluators.last.type,
        evaluated_by_id: b.layer_feature_evaluators.last.id,
        value_at: issued_at,
        is_functional: true
      )

      override = FeatureResultOverride.create! is_functional:, overridden_by: current_user

      feature_result.update! feature_result_override_id: override.id
      b.update_cache! @layer.id, feature.id, is_functional
    end

    render json: {success: true}
  rescue StandardError => error
    Rails.logger.error error

    render json: {success: false, error: error.message}, status: :unprocessable_entity
  end

  def delete_overridden_status
    @layer = layers.find params[:layer_id]
    authorize @layer
    feature = @layer.feature_class.find update_status_params[:id]
    issued_at = ForecastBulletin.find(update_status_params[:forecast_bulletin_id]).issued_at
    forecast_bulletins = ForecastBulletin.where(issued_at:)

    forecast_bulletins.each do |b|
      feature_result = FeatureResult.find_by(
        feature:,
        estimated_by: b,
        result_registering: b.last_completed_evaluation,
        evaluated_by_type: b.layer_feature_evaluators.last.type,
        evaluated_by_id: b.layer_feature_evaluators.last.id
      )
      feature_result.unoverride! unoverridden_by: current_user

      b.update_cache! @layer.id, feature.id, nil, true
    end

    render json: {success: true}
  rescue StandardError => error
    Rails.logger.error error
    render json: {success: false, error: error.message}, status: :unprocessable_entity
  end

  def features
    features = @layer.features params[:page], params[:pageSize]

    features = features.where(filter: params[:filter]) if params[:filter]
    features = features.order toponyme: :asc

    respond_to do |format|
      format.html
      format.json { render json: {count: features.count, data: features.map { |ft| ft.to_simple(@layer.id) }} }
    end
  end

  def features_filters
    filters = []
    if @layer.features.column_names.include? "filter"
      filters = [{name: "filter", choices: @layer.features.distinct.pluck("filter").index_with { |_k| true }}]
    end

    respond_to do |format|
      format.html
      format.json { render json: filters }
    end
  end

  def feature_groups
    group_options = feature_group_params[:group_options].filter(&:present?)
    respond_to do |format|
      format.json do
        if group_options.size > 2
          render json: {group_options: "Too many groups"}, status: :unprocessable_entity
        elsif group_options.empty?
          render json: {group_options: "Too few groups"}, status: :unprocessable_entity
        else
          feature_groups = @layer.feature_class.group(*group_options)
                                 .order(*group_options)
                                 .pluck(*group_options, Arel.sql("COUNT(*) AS count"))
                                 .map { |gp| {group: gp[..-2], count: gp[-1], selected: true} }
          render json: feature_groups
        end
      end
    end
  end

  def relations
  end

  # GET /layers/1/filters
  # GET /layers/1/filters.json
  def filters
    @forecast_bulletin = ForecastBulletin.where(id: params[:forecast_bulletin_id]).first
    respond_to { |format| format.json { render :filters } }
  end

  # GET /layers/1/progress.json
  def progress
    render json: {p: @layer.import_progress}
  end

  def features_by_ids
    @layerable = layers.find_by(uuid: params[:id]) || LayerAggregation.find_by(uuid: params[:id])
    authorize Layer
    fail ActiveRecord::RecordNotFound, "Layer not found" unless @layerable

    forecast_bulletin = ForecastBulletin.find_by id: params[:forecast_bulletin_id]
    features = @layerable.features_by_ids(params[:feature_ids]).map do |feature|
      feature.to_custom_geojson forecast_bulletin, @layerable
    end

    respond_to do |format|
      format.html
      format.json { render json: features }
    end
  rescue ActiveRecord::RecordNotFound => error
    render json: {error: error.message}, status: :not_found
  end

  def icons
    authorize Layer
    @icons = SvgIcon.all

    respond_to { |format| format.json { render json: @icons } }
  end

  def icon
    @layer = Layer.find params[:id]
    authorize @layer
    expires_in 60.minutes, public: true
    respond_to { |format| format.svg { render xml: @layer.icon.download if @layer.icon.attached? } }
  end

  private

  # Use callbacks to share common setup or constraints between actions.
  def set_layer
    set_organisation
    @layer = layers.find(params[:layer_id] || params[:id])
    @user = current_user
    breadcrumb @layer.name, @layer
    authorize @layer
  end

  def set_layers
    set_organisation
    Rails.logger.silence Logger::INFO do
      @layers = if current_user.superadmin? && params[:oid]
                  if Organisation.find_by(id: params[:oid]).present?
                    Layer.where(organisation_id: [params[:oid]] + (params[:public] ? [Organisation.public_org.id] : []))
                  else
                    Layer.where "0=1"
                  end
                elsif current_user.superadmin? && params[:map]
                  Map.find(params[:map]).organisation.layers
                elsif current_user.superadmin? && params[:lid]
                  if Layer.find_by(id: params[:lid]).present?
                    Layer.where organisation_id: Layer.find_by(id: params[:lid]).organisation
                  else
                    Layer.where "0=1"
                  end
                else
                  layers
                end
      if current_user.superadmin?
        @organisation = Organisation.find_by id: params[:oid]
        @organisations = Organisation.all
      end
    end
  end

  def association_params
    params.require(:association).permit({where: {}}, :gauging_station_id, :abc)
  end

  def update_features_params
    params.require(:features).permit(ids: [], values: {})
  end

  def update_status_params
    params.permit :layer_id, :id, :forecast_bulletin_id, :is_functional
  end

  def format_painting layer_params
    new_layer_params = layer_params
    unless layer_params[:str_paint].nil?
      str_paint = layer_params[:str_paint]
      paint = ActiveSupport::JSON.decode str_paint
      new_layer_params = layer_params.merge({paint:})
      new_layer_params.delete :str_paint
    end
    new_layer_params.except "str_paint"
  end

  def format_filter layer_params
    new_layer_params = layer_params
    unless layer_params[:original_layer_filter].nil?
      original_layer_filter = ActiveSupport::JSON.decode layer_params[:original_layer_filter]
      new_layer_params = layer_params.merge({group_options: original_layer_filter})
      new_layer_params.delete :original_layer_filter
    end
    new_layer_params.except "original_layer_filter"
  end

  # Never trust parameters from the scary internet, only allow the white list through.
  def layer_params
    params.require(:layer).permit(
      :id,
      :oid,
      :forecastable_model_id,
      :lid,
      :public,
      :is_resource,
      :is_imported,
      :locale,
      :name,
      :organisation_id,
      :layer_type_id,
      :layer_source_id,
      :url,
      :projection,
      :format,
      :version,
      :tiled,
      :z_index,
      :is_visible_by_default,
      :layers,
      :attributions,
      :opacity_by_default,
      :shapefile,
      :feature_identifier_attribute,
      :fa_icon,
      :svg_icon,
      :geometry_type,
      :str_paint,
      :original_layer_id,
      :original_layer_filter,
      :parent_filter,
      :label_format,
      :groupped_in,
      :zoom_level,
      group_options: %i[name filter]
    )
  end

  def scenario_params
    params.permit :organisation_id, :reference_type, :reference_id, :reference_level, :forecastable_model_id
  end

  def feature_group_params
    params.permit :id, :format, group_options: []
  end

  def features_params
    params.parmit filter: []
  end

  def search_params
    params.permit(
      :map,
      :children,
      :page,
      :per_page,
      {
        q: %i[
          id
          attribute_name
          attribute_value
          comparator
        ],
        pagination: %i[
          page
          per_page
        ],
        sort_by: %i[id desc]
      },
      :id,
      :format,
      {group_by: []}
    )
  end
end
