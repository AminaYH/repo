# frozen_string_literal: true

class PluginsController < ApplicationController
  before_action :set_plugins

  def public_routes
    authorize @plugins, policy_class: PluginPolicy

    routes = @plugins.values.flat_map { |plugin| (plugin.links || {})[:map].to_a }

    respond_to { |format| format.json { render json: routes } }
  end

  def private_routes
    authorize @plugins, policy_class: PluginPolicy

    routes = @plugins.values.flat_map { |plugin| (plugin.links || {})[:admin].to_a }

    respond_to { |format| format.json { render json: routes } }
  end

  private

  def set_plugins
    @plugins = Projections::Plugin.registered_plugins
  end
end
