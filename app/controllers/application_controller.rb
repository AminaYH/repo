# frozen_string_literal: true

class ApplicationController < ActionController::Base
  include ActiveStorage::SetCurrent

  if Settings.ldap_authenticatable
    rescue_from DeviseLdapAuthenticatable::LdapException do |exception|
      Rails.logger.error "LDAP error: #{exception}"
      render text: exception, status: :internal_server_error
    end
  end

  rescue_from Projections::License::Expired,
              Projections::License::Missing,
              Projections::License::Invalid,
              with: :license_error

  rescue_from ActiveRecord::RecordNotFound do |exception|
    fail exception if Rails.application.config.consider_all_requests_local

    Rails.logger.error "Record not found: #{exception}"
    respond_to do |format|
      format.html { render_404 }
      format.json { render json: {error: "Record not found", message: exception}, status: :not_found }
    end
  end

  rescue_from ActionController::BadRequest do |exception|
    fail exception if Rails.application.config.consider_all_requests_local

    Rails.logger.error "Bad request: #{exception}"
    respond_to do |format|
      format.html { render "errors/400", status: :bad_request, locals: {message: exception.message} }
      format.json { render json: {error: "Bad request", message: exception}, status: :bad_request }
    end
  end

  before_action :set_sentry_user,
                :check_license,
                :filter_out_api_user,
                :fix_params,
                :set_locale,
                :set_host,
                :check_desactivated
  before_action :set_organisation
  include Pundit::Authorization
  before_action :authenticate_user!, unless: :logging_in?

  after_action :verify_authorized, unless: :devise_controller? || :superadmin?
  before_action :connection_test
  rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized

  Projections::Plugin.include_helpers!

  private

  def render_404
    render "errors/404", status: :not_found
  end

  def render_400
    render "errors/400", status: :bad_request
  end

  def set_sentry_user
    Rails.logger.silence Logger::INFO do
      Sentry.set_user id: current_user&.id, email: current_user&.email, username: current_user&.username
    end
  end

  def set_host
    Rails.application.routes.default_url_options.merge!({host: request.host_with_port, protocol: request.protocol})
  end

  def organisation_params
    params.permit :oid, :organisation_id if current_user.superadmin?
  end

  def set_organisation
    Rails.logger.silence Logger::INFO do
      return if current_user.blank?

      @organisation = current_user.organisation
      # Rails.logger.warn "ORGA: #{params[:organisation_id]}"
      if current_user.superadmin? && (params[:oid] || params[:organisation_id])
        @organisation = Organisation.find(params[:oid] || params[:organisation_id])
      end
      nil unless @organisation
    end
  end

  def organisations
    return unless @organisation
    return Organisation.all if current_user.superadmin?

    Organisation.where id: [current_user.organisation.id] + @organisation.children.pluck(:id)
  end

  def users
    return unless @organisation

    @organisation.authorized_users
  end

  def maps
    return unless @organisation

    @organisation.authorized_maps
  end

  def contacts
    return unless @organisation

    @organisation.authorized_contacts
  end

  def assets
    return unless @organisation

    @organisation.authorized_assets
  end

  def shelters
    return unless @organisation

    @organisation.authorized_shelters
  end

  def vehicles
    return unless @organisation

    @organisation.authorized_vehicles
  end

  def documents
    return unless @organisation

    @organisation.authorized_documents
  end

  def placemarks
    return unless @organisation

    @organisation.authorized_placemarks
  end

  def action_plans
    return unless @organisation

    @organisation.authorized_action_plans
  end

  def layers
    return unless @organisation

    @organisation.authorized_layers
  end

  def forecastable_models
    return unless @organisation

    @organisation.authorized_forecastable_models
  end

  def forecast_bulletins
    return unless @organisation

    @organisation.authorized_forecast_bulletins
  end

  def crisis_cells
    return unless @organisation

    @organisation.authorized_crisis_cells
  end

  def conversations
    return Conversation if current_user.superadmin?

    @organisation.conversations
  end

  def safe_organisation current_value
    if current_user.superadmin?
      current_value.nil? ? Organisation.public_org : current_value
    elsif current_user.has_role?(:owner) && current_user.organisation.children.include?(current_value)
      current_value
    else
      current_user.organisation
    end
  end

  def underscore_params!
    params.deep_transform_keys!(&:underscore)
  end

  ##
  # checks if current user is a superadmin (skip authorization if user is a superadmin)
  # @return [Boolean] true if current_user is a superadmin with keyros role
  ##
  def superadmin?
    current_user.present? && current_user.superadmin?
  end

  def fix_params
    return if request.media_type == "application/json" && request.body.string.blank?

    return unless request.media_type == "application/json"

    params.merge! ActiveSupport::JSON.decode(request.body.string)
  end

  def filter_out_api_user
    return unless current_user&.api_only? && request.format.html?

    render "errors/api_html_access", layout: "empty"
  end

  # Checks if the user is logging in
  # @return [Boolean] true if the user is logging in
  # @return [Boolean] false if the user is not logging in
  def logging_in?
    params[:controller] == "devise/session" && params[:action] == "new"
  end

  def check_desactivated
    Rails.logger.silence Logger::INFO do
      sign_out current_user if current_user && current_user.organisation && current_user.organisation.desactivated_at
    end
  end

  # Renders the connection test page if the connection test mode is enabled
  # Useful to check if users can access Projections
  def connection_test
    if Settings.connexion_test_mode &&
       current_user.present? &&
       !current_user.has_role?(:admin) &&
       !(params[:controller] == "devise/sessions" &&
         params[:action] == "destroy")

      render "/users/test_connection", layout: "empty"
    end
  end

  # Sets the locale for the current user
  def set_locale
    I18n.locale = params[:locale] || :fr
  end

  # Fallback for not authorized users
  def user_not_authorized
    Rails.logger.error "User##{current_user.id} - #{current_user.username} not authorized to perform #{action_name} on #{controller_name}"
    respond_to do |format|
      format.html do
        flash[:alert] = t "not_authorized"
        redirect_to(request.referer || root_path)
      rescue ActionController::UrlGenerationError, ActionController::RedirectBackError => error
        Rails.logger.error "Error: #{error}"
        redirect_to "/"
      end
      format.json { render json: {error: t("not_authorized")}, status: :forbidden }
    end
  rescue ActionController::UrlGenerationError, ActionController::RedirectBackError => error
    Rails.logger.error "Error: #{error}"
    redirect_to "/"
  end

  #
  # Validates incoming queries token, when it comes from the service dependencies
  #
  # @return [nil] nil
  #
  def require_graph_origin
    return if Settings.api_key.present? && request.headers["HTTP_KEYROS_API_KEY"] == Settings.api_key

    fail "Invalid API key"
  end

  def check_license
    Projections::License.check! unless Rails.env.test?
  end

  def license_error exception
    Rails.logger.error "License error: #{exception}"
    respond_to do |format|
      format.html { render "errors/license", status: :forbidden, locals: {exception:}, layout: "empty" }
      format.json { render json: {error: "License error", message: exception}, status: :forbidden }
    end
  end

  def number? string
    true if Float string
  rescue StandardError
  end
  false
end
