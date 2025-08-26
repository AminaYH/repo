# frozen_string_literal: true
# == Schema Information
#
# Table name: geoservers
#
#  id                :integer          not null, primary key
#  name              :string           not null
#  url               :string           not null
#  workspace         :string           not null
#  postgis_datastore :string
#  env_user          :string           not null
#  env_password      :string           not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#

##
# Represents a Geoserver instance
# Overkill for now. Will be usefull to connect client Geoserver to the UI
class Geoserver < ApplicationRecord
  # https://github.com/sul-dlss/rgeoserver/blob/master/config/defaults.yml
  REST_OPTIONS = {
    geowebcache_url: "builtin",
    restclient: {
      logfile: Logger.new($stdout),
      timeout: 300,
      open_timeout: 60
    }
  }.freeze

  after_save :uncache_catalog
  validates :name, presence: true, uniqueness: true

  #
  # Creates the Projections' Geoserver model instance
  #
  # @return [Geoserver] The Geoserver model instance
  #
  def self.create_default!
    return if count.positive?

    create!(
      name: "Projections",
      postgis_datastore: "postgis",
      url: "http://#{Settings.geoserver_host}:#{Settings.geoserver_port}/geoserver/rest",
      workspace: Settings.default_layer_workspace,
      env_user: "GEOSERVER_ADMIN_USER",
      env_password: "GEOSERVER_ADMIN_PASSWORD"
    )
  end

  #
  # Remove the workspaces ans catalog cache from Projections
  #
  # @return [nil] nil
  #
  def uncache_catalog
    @workspaces = @catalog = nil
  end

  #
  # Returns the default catalog and caches it
  #
  # @return [<Type>] <description>
  #
  def catalog
    options = REST_OPTIONS.merge url: rest_url, user: user, password: password
    @catalog ||= RGeoServer::Catalog.new options
  end

  def projections_workspace
    catalog.get_workspace workspace
  end

  def datastore
    catalog.get_data_store workspace, postgis_datastore
  end

  def feature_types
    datastore.featuretypes
  end

  def feature_type layer
    feature_types.find { |l| l.name == layer.feature_type }
  end

  def rest_url
    "#{url}/rest"
  end

  def url_with_authentication
    url.gsub %r{^(https?://)}, "\\1#{user}:#{password}@"
  end

  def user
    ENV.fetch env_user, nil
  end

  def password
    ENV.fetch env_password, nil
  end
end
