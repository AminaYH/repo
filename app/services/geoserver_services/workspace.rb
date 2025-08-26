# frozen_string_literal: true

module GeoserverServices
  module Workspace
    def self.included base
      base.extend ClassMethods
    end

    def workspace
      @workspace ||= @layer ? @layer.workspace : GeoserverService::WORKSPACE
      fails NullWorkspaceError, "Workspace not defined" unless @workspace

      @workspace
    end

    def workspace_url format = nil
      url = ["#{GeoserverService::BASE_URL}/workspaces/"]
      url << workspace
      url << ".#{format}" if format
      url.join
    end

    module ClassMethods
      def workspaces_url
        "#{GeoserverService::BASE_URL}/workspaces"
      end

      def workspace_exists? name = GeoserverService::WORKSPACE
        result = RestClient.get workspaces_url
        ws = JSON.parse(result)["workspaces"]["workspace"]
        ws.present? && ws.any? { |w| w["name"] == name }
      end

      def create_workspace
        return if workspace_exists?

        RestClient.post workspaces_url, workspace_definition.to_json, content_type: "application/json"
      end

      def workspace_definition
        {
          workspace: {
            name: GeoserverService::WORKSPACE
          }
        }
      end
    end

    class NullWorkspaceError < StandardError; end
  end
end
