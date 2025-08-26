# frozen_string_literal: true

class FeaturesController < ApplicationController
  before_action :set_layer, except: %i[search adress update_bulk]
  before_action :set_feature_class, only: %i[definition]
  before_action :set_feature,
                only: %i[
                  show
                  weather
                  vigicrues
                  results
                  update
                  configuration
                  plans
                  update_results
                  update_status
                  geometry
                  update_geometry
                ]
  before_action :underscore_params!, only: %i[update update_bulk]

  def index
    f = %i[geom_final wkb_geometry id layer_id gauging_station_id].map(&:to_s)
    page = search_params[:page] || 0
    per_page = search_params[:per_page]
    group_by = search_params[:group_by] || []
    attributes = @layer.feature_class.attribute_names - f

    @feature_definition = @feature_class.attribute_js_types @feature_class.public_attributes
    q = JSON.parse(search_params[:q] || "{}").symbolize_keys
    order = q.delete(:s) || ["label"]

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
  end

  def show
    authorize @feature, policy_class: FeaturePolicy
    respond_to { |format| format.json { render json: @layer.map_format(@feature, nil) } }
  end

  def update
    authorize @feature, policy_class: FeaturePolicy
    respond_to do |format|
      conf_params = update_params.except :label, :id, :layer_id, :format

      Rails.logger.info conf_params

      success = if conf_params[:img]
                  @feature.update img: conf_params[:img]
                elsif @feature.configuration.nil?
                  @feature.create_configuration conf_params
                else
                  @feature.configuration.update conf_params
                end

      if success
        format.json { render :show, status: :ok, location: @layer }
      else
        format.json { render json: @feature.configuration.errors, status: :unprocessable_entity }
      end
    end
  end

  def edit_bulk
    set_configurations
    Rails.logger.debug @layers
    authorize @layers, policy_class: FeaturePolicy

    respond_to do |format|
      ret = {}
      total_count = @configurations.count
      uniq_columns = []
      @configurations.column_names.excluding(%w[id feature_id feature_type created_at updated_at label]).each do |col|
        uniq_columns << col if @configurations.distinct(col).pluck(col).map(&:presence).uniq.size == 1
      end
      uniq_columns.sort.uniq
      ret["editable_columns"] = uniq_columns
      conf = @configurations.first
      ret["common_values"] = {}
      uniq_columns.each { |col| ret["common_values"][col] = conf[col] }
      if total_count == 1
        ret["editable_columns"] += %w[contacts label]
        ret["common_values"]["contacts"] = conf.contacts.map do |contact|
          contact.organisational_form(current_user.organisation, current_user.superadmin?)
        end
        ret["common_values"]["label"] = conf.feature.label
      end
      ret["editable_columns"] += ["action_plans"]
      ret["common_values"]["action_plans"] =
        @configurations
        .includes(:feature_configuration_action_plans)
        .map { |config| config.action_plans_attributes(@organisation) }
        .flatten.uniq
        .map { |a| {id: a.id, name: a.name, assigned_to: a.impacted_features.count} }
      format.json { render json: ret, status: :ok }
    end
  end

  def update_bulk
    set_configurations
    authorize @layers, policy_class: FeaturePolicy
    respond_to do |format|
      ret = {}
      success = @configurations.update_all(
        update_params.except(
          :ids,
          :format,
          :controller,
          :contacts,
          :action_plans
        ).to_h
      )
      if update_params.key? :contacts
        new_contacts = contacts.find update_params[:contacts]
        @configurations.each do |c|
          c.contacts = c.contacts.where.not(organisation: @organisation) + new_contacts
          success = (success and c.save!)
        end
      end

      ret = {label: update_params[:label]} if update_params.key?(:label) && (@configurations.count == 1)
      if success
        format.json { render json: ret, status: :ok }
      else
        format.json { render json: @configurations.errors, status: :unprocessable_entity }
      end
    end
  end

  def action_plans_bulk
    set_configurations
    authorize @layers, policy_class: FeaturePolicy
    respond_to do |format|
      if update_params.key? :action_plans
        success = true
        new_action_plans = action_plans.find update_params[:action_plans]
        @configurations.each do |c|
          c.action_plans = new_action_plans
          success = (success and c.save!)
        end
      else
        success = false
      end
      if success
        format.json { render json: {}, status: :ok }
      else
        format.json { render json: @configurations.errors, status: :unprocessable_entity }
      end
    end
  end

  def configuration
    authorize @layer

    respond_to { |format| format.json }
  end

  def plans
    authorize @layer

    respond_to { |format| format.json }
  end

  def definition
    respond_to { |format| format.json }
  end

  def search
    authorize Layer
    organisation = if current_user.superadmin? && (params[:map] || params[:oid])
                     if params[:map]
                       Map.find(params[:map]).organisation
                     else
                       Organisation.find params[:oid]
                     end
                   else
                     current_user.organisation
                   end

    features = organisation.search_features params[:q], params[:res_format], (params[:mode] == "stakes-only")
    render json: features
  end

  def references
    authorize Layer
    features = @organisation.references.map do |layer|
      layer.features.map { |feature| {id: feature.ogc_fid, name: feature.label, type: layer.feature_class_name} }
    end
.flatten
    render json: features
  end

  def adress
    authorize Layer
    Rails.logger.info params[:q]
    features = current_user.organisation.search_adress params[:q]

    render json: features
  end

  def result_attributes
    result_attributes = JSON.parse @layer.feature_result_attributes
    authorize result_attributes, policy_class: FeaturePolicy
    respond_to { |format| format.json { render json: result_attributes } }
  end

  def weather
    lon_lat = execute_sql! "SELECT St_AsText(ST_Transform(wkb_geometry, 4326)) AS lon_lat FROM #{@layer.sql_table_with_schema} WHERE ogc_fid=#{@feature.ogc_fid}"
    lon_lat = lon_lat[0]["lon_lat"].split("(").last.split(")").first.split
    ret = OpenmeteoService.get_daily_weather lon_lat[1], lon_lat[0]

    render json: ret
  end

  def vigicrues
    ret = {}
    unless @feature["cdstationh"].nil?
      ret["obs"] = VigicruesService.get_observations @feature[:cdstationh], params[:var]
      ret["prev"] = VigicruesService.get_previsions @feature[:cdstationh], params[:var]
      ret["zich"] = VigicruesService.get_zich @feature[:cdstationh] if current_user.superadmin?
    end
    render json: ret
  end

  def geometry
    render json: {id: @feature.ogc_fid, layerId: @layer.id, geometry: JSON.parse(@feature.geojson)}
  end

  def update_geometry
    render json: {status: :not_implemented} if @layer.geometry_type == "line"
    if @feature.update_geometry_from_geojson params[:geometry]
      ThreatsEvaluatorLayerJob.perform_now @layer, feature_ids: [@feature.id], force: true
      render json: {message: "Geometry updated successfully", id: @feature.id}, status: :ok
    else
      render json: {error: "Update failed"}, status: :unprocessable_entity
    end
  end

  def results
    results = @layer.organisation.forecastable_models.first.last_results
    ret = results.where(feature_type: @layer.feature_class_name, feature_id: @feature.id)
                 .order(:value_at)
                 .map { |r| {value_at: r.value_at}.merge r.details.except("touched") }
                 .flatten.each_with_index.to_h { |row, index| [index, row] }
    render json: ret
  end

  def update_results
    checklist = params[:values].to_unsafe_h
    opening = checklist.map { |_k, v| v["opening"] }
    results = @layer.organisation.forecastable_models.first.last_results
    results.where(feature_type: @layer.feature_class_name, feature_id: @feature.id)
           .order(:value_at).each_with_index do |result, idx|
      next if checklist[idx.to_s][:touched].nil?

      msg = "#{@feature.label} | #{result.value_at} |"
      result.details = result.details || {}
      new_values = checklist[idx.to_s]
      new_values.delete "touched"
      new_values.delete "value_at"
      cnt_new = 0
      event_details = new_values.filter_map do |k, v|
        if result.details[k] == v
          "#{k}: #{result.details[k]}"
        else
          cnt_new += 1
          "#{k}: #{new_values[k]}*(#{result.details[k]})"
        end
      end
      result.details = result.details.merge new_values
      result.is_functional = new_values["opening"].nil? ? result.is_functional : new_values["opening"]
      result.save!
      next unless cnt_new

      msg += event_details.join ", "

      Event.create!(
        created_by: current_user,
        organisation: @layer.organisation,
        type: "Event::Checklist",
        action: "updated",
        eventable: result,
        details: msg
      )
    end

    @feature.update d0: opening[0], d05: opening[1], d1: opening[2], d2: opening[3]
    render json: "OK"
  end

  def update_status
    status = params[:values].to_unsafe_h
    if %w[pcs_status dicrim_status commercial_status].include? status["field"]
      @layer.features.where(ogc_fid: @feature.ogc_fid).update_all "#{status["field"]}='#{status["status"]}'"
      render json: "OK"
    else
      render json: "", status: :not_found
    end
  end

  private

  # Use callbacks to share common setup or constraints between actions.
  def set_layer
    return if (request.base_url + request.path).exclude? "layers"

    @layer = layers.find layer_params[:layer_id]
    @feature_class = @layer.feature_class
    breadcrumb @layer.name, @layer
    authorize @layer
  end

  def set_feature
    @feature = @layer.features.find_by ogc_fid: params[:id]
  end

  def set_feature_class
    return if (request.base_url + request.path).exclude?("features") || params[:feature_class_name].blank?

    @layer = Layer.find_by feature_class_name: params[:feature_class_name]
    @feature_class = @layer.feature_class unless @layer.nil?
    breadcrumb @layer.name, @layer
    authorize @layer
  end

  def set_configurations
    id_layer = params[:ids].map { |id| id[0] }
                           .uniq
                           .index_with do |layer_id|
      layers.find(layer_id).import_feature_class_name
    end

    conditions = params[:ids].map do |id|
      "(\"feature_id\"=#{id[1]} AND \"feature_type\"='#{id_layer[id[0]]}')"
    end.join " OR "

    @configurations = FeatureConfiguration.where conditions
    @layers = params[:ids].map { |id| id[0] }
                          .uniq
    @organisation = Layer.find(params[:ids][0][0].to_i).organisation

    return if @configurations.count == params[:ids].length

    params[:ids].each do |id|
      ft = layers.find(id[0]).features.find(id[1])
      ft.create_configuration if ft.configuration.nil?
    end
    @configurations = FeatureConfiguration.where conditions
  end

  def search_params
    params.permit(
      :page,
      :per_page,
      :q,
      :id,
      :show_functional,
      :disabled_intervals,
      :visible_layers,
      :format,
      :res_format,
      :mode,
      :map,
      :oid,
      group_by: []
    )
  end

  def adress_params
    params.permit :format, :q
  end

  def show_params
    params.permit :layer_id, :id
  end

  def layer_params
    params.permit :format, :layer_id
  end

  def features_params
    params.permit :id, :var
  end

  def underscore_params!
    params.deep_transform_keys!(&:underscore)
  end

  def update_params
    params.permit(
      :format,
      :label,
      :img,
      :criticality,
      :hazard_limitation,
      :affected_population,
      :repair_cost,
      :repair_delay,
      :organigram,
      :comments,
      :field,
      :values,
      affected_population_attributes: [],
      contacts: [],
      action_plans: [],
      ids: [[]]
    )
  end
end
