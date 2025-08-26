# frozen_string_literal: true

require "rest-client"

# Service communication with Geoserver
class GeoserverService
  include GeoserverServices::Datastore
  include GeoserverServices::FeatureType
  include GeoserverServices::Layer
  include GeoserverServices::Style
  include GeoserverServices::Workspace
  include GeoserverServices::GeoWebCache
  # include GeoserverServices::LayerGroup

  DATASTORE = "postgis"
  WORKSPACE = "topp"
  GEOSERVER_BASE_URL = "#{Settings.geoserver_host}:#{Settings.geoserver_port}/geoserver".freeze
  GEOSERVER_URL    = "http://#{Settings.geoserver_username}:#{Settings.geoserver_password}@#{GEOSERVER_BASE_URL}".freeze
  BASE_URL         = "#{GEOSERVER_URL}/rest".freeze
  STYLES_DIRECTORY = Rails.root.join("app/assets/geoserver_styles").freeze
  WORKSPACE_PATH   = "#{BASE_URL}/workspaces/#{WORKSPACE}".freeze
  DATASTORE_PATH   = "#{WORKSPACE_PATH}/datastores/#{DATASTORE}".freeze
  STYLE_PATH       = "#{WORKSPACE_PATH}/styles".freeze
  DEFAULT_STYLE    = "dysfunctional"

  DEFAULT_LAYER_STYLE_CONFIG = {
    defaultStyle: {
      name: DEFAULT_STYLE,
      workspace: WORKSPACE,
      href: "#{STYLE_PATH}/#{DEFAULT_STYLE}.json"
    }
  }.freeze
  # RestClient.log = $stdout

  def self.setup!
    create_workspace
    create_datastore
    copy_base_icons!
  end

  def self.copy_base_icons!
    FileUtils.cp_r(
      Rails.root.join("app/assets/images/geoserver-icons"),
      File.join(STYLES_DIRECTORY, "icons", "base")
    )
  end

  def self.reset_cache
    RestClient.post("#{BASE_URL}/reset", {})
  end

  def initialize layer
    @layer = layer
  end
end
