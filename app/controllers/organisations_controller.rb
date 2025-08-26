# frozen_string_literal: true

class OrganisationsController < ApplicationController
  before_action :set_local_organisation,
                except: %i[index new upload]
  # GET /organisations or /organisations.json
  def index
    @organisations = Organisation.all
    authorize @organisations
  end

  # GET /organisations/1 or /organisations/1.json
  def show
    authorize @organisation
  end

  # GET /organisations/new
  def new
    @organisation = Organisation.new
    @organisation.expire_at = (Time.zone.now + 1.year)
    @organisation.license = "Standard"
    @organisation.nb_users = 20
    @organisation.nb_admins = 10

    @epcis = Organisation.public_org.layers.find_by(name: "EPCI").features
    @epci = params[:epci]
    @organisation.name = @epcis.find(@epci).nom if @epci
    @dpts = Organisation.public_org.layers.find_by(name: "Départements").features
    authorize @organisation
  end

  def settings
    authorize @organisation
    @url = can_act_as_superadmin? ? settings_organisation_path(@organisation) : settings_organisations_path
    @shares = @organisation.my_sharings share_scope: :all_resources
    @resources = %w[Document ActionPlan Contact Asset Shelter Vehicle]
    @targets = @organisation.siblings
    render layout: "organisation_tabs"
  end

  def update_settings
    authorize @organisation

    respond_to do |format|
      settings_link = can_act_as_superadmin? ? settings_organisation_path(@organisation) : settings_organisations_path
      settings_params.delete :logo if settings_params[:logo].blank?
      if @organisation.update settings_params.except(:resource_shares_attributes)
        if settings_params[:resource_shares_attributes].present?
          process_shared_resources settings_params[:resource_shares_attributes]
        end
        format.html { redirect_to settings_link, notice: t("organisation_updated_successfuly") }
        format.json { render :show, status: :ok, location: @organisation }
      else
        @resources = %w[contacts assets shelters vehicles documents action_plans]
        @targets = @organisation.siblings
        @shares = @organisation.my_sharings share_scope: :all_resources
        format.html { render :settings, layout: "organisation_tabs", status: :unprocessable_entity }
        format.json { render json: @organisation.errors, status: :unprocessable_entity }
      end
    end
  end

  def users_list
    authorize @organisation
    @users = @organisation.users
    render layout: "organisation_tabs"
  end

  def children
    authorize @organisation
    render layout: "organisation_tabs"
  end

  def crisis_cells
    authorize @organisation
    @crisis_cells = @organisation.crisis_cells
    render layout: "organisation_tabs"
  end

  def child
    authorize @organisation
    @organisation = Organisation.new parent: @organisation
    if @organisation.parent.layers.adress.first
      existings = @organisation.parent.children.map(&:name)
      @communes = @organisation.parent.layers.adress.first.features.distinct.pluck(:commune).compact
      @communes = @communes.filter { |comm| !existings.include?(comm) }
      @communes = @communes.sort
    end
    render :new
  end

  # GET /organisations/1/edit
  def edit
    @auth_users = @organisation.users
    @users = @auth_users.standard.visible_by current_user
    @api_users = @auth_users.api.visible_by current_user
    params[:organisation_id] = params[:id]
    authorize @organisation
    render layout: "organisation_tabs"
  end

  # POST /organisations or /organisations.json
  def create
    @organisation = Organisation.new organisation_params.except "epci"
    authorize @organisation
    success = @organisation.save
    if organisation_params["epci"]
      SeedDepartementJob.perform_later(
        {
          epci_id: organisation_params["epci"],
          organisation_id: @organisation.id,
          download_bdtopo: true,
          requester_id: current_user.id
        }
      )
    end
    if @organisation.parent && @organisation.parent.maps.any?
      SubMapBuilder.perform_later({child_organisation_id: @organisation.reload.id})
    end
    respond_to do |format|
      if success
        format.html do
          redirect_to edit_organisation_url(@organisation), notice: t("organisation_created_successfuly")
        end
        format.json { render :show, status: :created, location: @organisation }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @organisation.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /organisations/1 or /organisations/1.json
  def update
    @organisation = Organisation.find params[:id]
    authorize @organisation
    respond_to do |format|
      if @organisation.update organisation_params
        format.html { redirect_to edit_organisation_url(@organisation), notice: t("organisation_updated_successfuly") }
        format.json { render :show, status: :ok, location: @organisation }
      else
        format.html { render :edit, layout: "organisation_tabs", status: :unprocessable_entity }
        format.json { render json: @organisation.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /organisations/1 or /organisations/1.json
  def destroy
    authorize @organisation
    if @organisation.desactivated_at && current_user.superadmin?
      @organisation.destroy
      notice = t "organisation_destroyed_successfuly"
    else
      @organisation.desactivate!
      notice = t "organisation_desactivated_successfuly"
    end

    respond_to do |format|
      format.json { head :no_content }
      format.html do
        redirect_to current_user.superadmin? ? organisations_url : children_organisations_url,
                    notice:
      end
    end
  end

  def upload
    authorize Organisation
    respond_to do |format|
      attached = upload_file current_user.organisation
      format.html { render json: attached, status: :ok }
    end
  end

  def upload_for_organisation
    authorize @organisation
    respond_to do |format|
      attached = upload_file @organisation
      format.html { render json: attached, status: :ok }
    end
  end

  private

  def upload_file organisation
    document = organisation.documents.create
    metadata = {public: params[:public], path: params[:path]}
    document.attach params[:file]
    document.folder_path = metadata[:path]
    document.file.attachment.update! metadata: metadata
    document.save
    {
      id: document.id,
      url: rails_blob_url(document.file)
    }
  end

  # Use callbacks to share common setup or constraints between actions.
  def set_local_organisation
    @current_user = current_user
    @organisation = organisations.find params[:id] if params[:id]
  end

  # Only allow a list of trusted parameters through.
  def organisation_params
    permitted = %i[name nb_users nb_admins filter parent_id]
    permitted += %i[license expire_at epci] if current_user.superadmin?
    params.require(:organisation).permit(permitted)
  end

  def settings_params
    params.require(:organisation).permit :logo,
                                         resource_shares_attributes: %i[
                                           id
                                           resource_type
                                           share_target
                                           target_organisation_id
                                         ]
  end

  def upload_params
    params.permit :file, :public, :path
  end

  def can_act_as_superadmin?
    @organisation &&
      (current_user.superadmin? ||
        (current_user.has_role?(:owner) &&
        current_user.organisation.children.include?(@organisation))
      ) && @organisation != current_user.organisation
  end

  def process_shared_resources shared_params
    shared_params.each do |param|
      p param
      existing_share = @organisation.resource_shares.find_by share_scope: "all_resources",
                                                             resource_type: param["resource_type"]
      if existing_share
        if param["share_target"] == "no_one"
          existing_share.destroy
        else
          existing_share.update share_target: param["share_target"],
                                target_organisation_id: param["target_organisation_id"]
        end
      elsif param["share_target"] != "no_one"
        @organisation.resource_shares.create share_scope: "all_resources",
                                             resource_type: param["resource_type"],
                                             share_target: param["share_target"],
                                             target_organisation_id: param["target_organisation_id"]
      end
    end
  end
end
