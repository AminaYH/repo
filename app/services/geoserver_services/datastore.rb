# frozen_string_literal: true

module GeoserverServices
  # SEE: https://docs.geoserver.org/latest/en/api/#1.0.0/datastores.yaml
  module Datastore
    def self.included base
      base.extend ClassMethods
    end

    # @description: Get the datastores of the workspace from the geoserver
    # @param [String] format
    # @return [String]
    # @example
    #  GeoserverServices::Datastore.datastores_url('json')
    # => "http://localhost:8080/geoserver/rest/workspaces/topp/datastores.json"
    def datastores_url format = nil
      url = ["#{workspace_url}/datastores"]
      url << ".#{format}" if format.present?
      url.join
    end

    # @description: Get the default datastore of the default workspace from the geoserver
    # @param [String] format
    # @return [String]
    # @example
    #  GeoserverServices::Datastore.datastore_url
    #  => "http://localhost:8080/geoserver/rest/workspaces/topp/datastores/postgis_datastore.json"
    def datastore_url format = nil
      url = ["#{datastores_url}/#{GeoserverService::DATASTORE}"]
      url << ".#{format}" if format.present?
      url.join
    end

    module ClassMethods
      # @description: Get the datastores of the default workspace from the geoserver
      # @param [String] format
      # @return [String]
      # @example
      #  GeoserverServices::Datastore.datastores_url('json')
      # => "http://localhost:8080/geoserver/rest/workspaces/topp/datastores.json"
      def datastores_url format = nil
        url = ["#{GeoserverService::BASE_URL}/workspaces/#{GeoserverService::WORKSPACE}/datastores"]
        url << ".#{format}" if format.present?
        url.join
      end

      # @description: Get the default datastore of the default workspace from the geoserver
      # @param [String] format
      # @return [String]
      # @example
      #  GeoserverServices::Datastore.datastore_url
      #  => "http://localhost:8080/geoserver/rest/workspaces/topp/datastores/postgis_datastore.json"
      def datastore_url format = nil
        url = ["#{datastores_url}/#{GeoserverService::DATASTORE}"]
        url << ".#{format}" if format.present?
        url.join
      end

      # @description: Get the datastore from the geoserver
      # @return: [Hash] The datastore
      # @return: [nil] If the datastore does not exist
      # @example:
      #  GeoserverServices::Datastore.datastore
      # => {
      #   "dataStore" => {
      #     "name" => "postgis_datastore",
      #     "type" => "PostGIS",
      #     "enabled" => true,
      #     "workspace" => {
      #       "name" => "geoserver",
      #       "href" => "http://localhost:8080/geoserver/rest/workspaces/geoserver.json"
      #     },
      #     "connectionParameters" => {
      #       "entry" => [
      #         {
      #           // ...
      #         }
      #       ]
      #     },
      #     "href" => "http://localhost:8080/geoserver/rest/workspaces/geoserver/datastores/postgis_datastore.json"
      #   }
      # }
      def datastore
        return unless datastore_exists?

        RestClient.get "#{GeoserverService::DATASTORE_PATH}.json"
      end

      # @description: Check if the datastore exists
      # @return [Boolean] true if datastore exists
      def datastore_exists?
        result = JSON.parse RestClient.get(datastores_url(:json))
        result["dataStores"] &&
          result["dataStores"]["dataStore"] &&
          result["dataStores"]["dataStore"].any? do |ft|
            ft["name"] == GeoserverService::DATASTORE
          end
      end

      # @description: Create a datastore
      # @return [RestClient::Response] response from geoserver
      # @raise [RestClient::Exception] if datastore already exists
      # @raise [RestClient::Exception] if datastore creation failed
      def create_datastore
        return if datastore_exists?

        RestClient.post(
          "#{GeoserverService::WORKSPACE_PATH}/datastores",
          datastore_config.to_json,
          content_type: "application/json"
        )
      end

      # @description: Datastore configuration as a hash for geoserver
      # @return [Hash] datastore configuration
      def datastore_config
        {
          dataStore: {
            name: GeoserverService::DATASTORE,
            type: "PostGIS",
            enabled: true,
            workspace: {
              name: GeoserverService::WORKSPACE,
              href: "#{GeoserverService::WORKSPACE_PATH}.json"
            },
            connectionParameters: {
              entry: [
                {
                  "@key": "Estimated extends",
                  "$": true
                },
                {
                  "@key": "schema",
                  "$": "public"
                },
                {
                  "@key": "encode functions",
                  "$": false
                },
                {
                  "@key": "Expose primary keys",
                  "$": true
                },
                {
                  "@key": "validate connections",
                  "$": true
                },
                {
                  "@key": "Support on the fly geometry simplification",
                  "$": true
                },
                {
                  "@key": "create database",
                  "$": false
                },
                {
                  "@key": "preparedStatements",
                  "$": "false"
                },
                {
                  "@key": "database",
                  "$": Geoserver.connection_db_config.configuration_hash[:database]
                },
                {
                  "@key": "port",
                  "$": Geoserver.connection_db_config.configuration_hash[:port]
                },
                {
                  "@key": "passwd",
                  "$": Geoserver.connection_db_config.configuration_hash[:password]
                },
                {
                  "@key": "Session startup SQL",
                  "$": "SET search_path TO #{Geoserver.connection_db_config.configuration_hash[:schema_search_path]}"
                },
                {
                  "@key": "host",
                  "$": Geoserver.connection_db_config.configuration_hash[:host]
                },
                {
                  "@key": "dbtype",
                  "$": "postgis"
                },
                {
                  "@key": "namespace",
                  "$": "http://#{GeoserverService::WORKSPACE}"
                },
                {
                  "@key": "Loose bbox",
                  "$": true
                },
                {
                  "@key": "Test while idle",
                  "$": true
                },
                {
                  "@key": "Batch insert size",
                  "$": 100
                },
                {
                  "@key": "user",
                  "$": Geoserver.connection_db_config.configuration_hash[:username]
                }
              ]
            },
            _default: true
          }
        }
      end
    end
  end
end
