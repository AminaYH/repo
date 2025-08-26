# frozen_string_literal: true

class UsersController < ApplicationController
  before_action :set_breadcrumb
  before_action :set_user, only: %i[show edit update destroy generate_token delete_token]
  before_action :set_local_organisation, only: %i[new create edit update destroy]
  skip_after_action :verify_authorized, only: [:tos]

  # GET /users
  # GET /users.json
  def index
    @auth_users = users
    @users = users.standard.visible_by current_user
    @api_users = users.api.visible_by current_user
    authorize @users
  end

  # GET /users/1
  # GET /users/1.json
  def show
  end

  # GET /users/new
  def new
    @user = if params[:user].present?
              User.new user_params
            else
              User.new role: Role.default
            end
    @user.organisation = safe_organisation @organisation
    authorize @user
  end

  # GET /users/1/edit
  def edit
    @organisation = @user.organisation
    breadcrumb t("edit"), edit_user_path(@user)
  end

  # GET /users/me
  # GET /users/me.json
  def me
    @user = current_user
    authorize @user
    respond_to do |format|
      format.html { render :edit }
      format.json { render :show }
    end
  end

  # POST /users/token
  # POST /users/token.json
  def generate_token
    authorize @user
    respond_to do |format|
      if @user.generate_token
        format.html { redirect_to @user, notice: t("Token_generated") }
        format.json { render :show, status: :ok, location: @user }
      else
        format.html { render :show, location: @user }
        format.json { render :show, status: :internal_server_error, location: @user }
      end
    end
  end

  # DELETE /users/token
  # DELETE /users/token.json
  def delete_token
    authorize @user
    @user.delete_token
    respond_to do |format|
      if @user.save
        format.html { redirect_to @user, notice: t("Token_deleted") }
        format.json { render :show, status: :ok, location: @user }
      else
        format.html { render :show, location: @user }
        format.json { render :show, status: :internal_server_error, location: @user }
      end
    end
  end

  # POST /users
  # POST /users.json
  def create
    # roles = Role.where(id: user_params[:roles_attributes][:id]).all if user_params[:roles_attributes]
    # hashed_user_params = user_params
    # hashed_user_params.delete :roles_attributes

    @user = User.new user_params
    @user.organisation = safe_organisation @user.organisation
    @organisation = @user.organisation

    authorize @user

    respond_to do |format|
      if @user.save
        format.html { redirect_to after_save_redirect(@user), notice: t("User_created") }
        format.json { render :show, status: :created, location: @user }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @user.errors, status: :unprocessable_entity }
      end
    rescue User::MaximumRoleCountReached => error
      @user.errors.add :license, error.message
      format.html { render :new, status: :unprocessable_entity }
      format.json { render json: @user.errors, status: :unprocessable_entity }
    end
  end

  # PATCH/PUT /users/1
  # PATCH/PUT /users/1.json
  def update
    filtered_params = user_params
    if filtered_params[:password_confirmation].blank? && filtered_params[:password].blank?
      filtered_params = filtered_params.except(:password, :password_confirmation)
    end

    respond_to do |format|
      if @user.update filtered_params
        format.html do
          bypass_sign_in @user if @user.id == current_user.id
          redirect_to after_save_redirect(@user), notice: t("User_updated")
        end
        format.json { render :show, status: :ok, location: @user }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @user.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /users/1
  # DELETE /users/1.json
  def destroy
    @user.destroy
    respond_to do |format|
      format.html { redirect_to after_save_redirect(@user), notice: t("User_destroyed") }
      format.json { head :no_content }
    end
  end

  def tos
    send_file Rails.root.join("kairos-projections_cgu.pdf").to_s, type: "application/pdf", x_sendfile: true
  end

  private

  def set_breadcrumb
    breadcrumb "Utilisateurs", users_path
  end

  def set_local_organisation
    @organisation = organisations.find params[:organisation_id] if params[:organisation_id]
  end

  def after_save_redirect user
    return edit_user user if user == current_user

    current_user.organisation == user.organisation ? users_list_organisations_url : users_list_organisation_url(user.organisation)
  end

  # Use callbacks to share common setup or constraints between actions.
  def set_user
    @user = users.visible_by(current_user).find(params[:id])
    authorize @user
    breadcrumb @user.username || @user.id.to_s, @user
  end

  # Never trust parameters from the scary internet, only allow the white list through.
  def user_params
    params.require(:user).permit(
      :first_name,
      :last_name,
      :email,
      :username,
      :password,
      :password_confirmation,
      :organisation_id,
      :api_token,
      :api_only,
      :role_id,
      crisis_cell_ids: []
    )
  end
end
