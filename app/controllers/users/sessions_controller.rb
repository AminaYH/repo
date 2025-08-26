# frozen_string_literal: true

class Users::SessionsController < Devise::SessionsController # rubocop:disable Style/ClassAndModuleChildren
  # before_action :configure_sign_in_params, only: [:create]

  # GET /resource/sign_in

  # POST /resource/sign_in
  def create
    if organisation_desactivated?
      user = User.find_by(username: params[:user][:username]) if params[:user]
      sign_out user
      redirect_to new_user_session_path, alert: t("organisation_desactivated")
    else
      super
      flash.delete :notice
      Event::User.create eventable: @user
    end
  end

  # DELETE /resource/sign_out

  # protected

  # If you have extra params to permit, append them to the sanitizer.
  # def configure_sign_in_params
  #   devise_parameter_sanitizer.permit(:sign_in, keys: [:attribute])
  # end

  private

  def organisation_desactivated?
    user = User.find_by(username: params[:user][:username]) if params[:user]
    user && user.organisation && !user.organisation.desactivated_at.nil?
  end
end
