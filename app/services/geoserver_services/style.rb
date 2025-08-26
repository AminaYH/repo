# frozen_string_literal: true

require "color"
require "rexml/document"

module GeoserverServices
  module Style
    def self.included base
      base.extend ClassMethods
    end

    def style_exists?
      self.class.style_exists? @layer.layer_type.name, @layer
    end

    def create_style
      self.class.create_style @layer.layer_type.name, @layer
    end

    def update_style
      self.class.update_style @layer.layer_type.name, @layer
    end

    def layer_style_url
      URI.join GeoserverService::STYLE_PATH, "#{@layer_type}_#{@layers}"
    end

    # @description: Deletes the layer from geoserver
    # @return [Boolean] true if the layer was deleted, false otherwise
    # @return [nil] if the layer was not found
    # @return [nil] if layer#skip_geoserver_management is true
    def delete_layer_style!
      return if @layer.skip_geoserver_management

      Rails.logger.info "Deleting layer style of: #{@layer.name}"
      RestClient.delete layer_style_url.to_s
    rescue RestClient::NotFound => error
      Rails.logger.error error.message
    end

    module ClassMethods
      def style_exists? name, layer
        result = RestClient.get GeoserverService::STYLE_PATH
        styles = JSON.parse(result.body)["styles"]["style"]
        styles&.any? { |style| style["name"] == "#{name}_#{layer.layers}" }
      end

      def style_definition name, layer
        {
          style: {
            name: "#{name}_#{layer.layers}",
            filename: "#{name}_#{layer.layers}.sld"
          }
        }
      end

      def create_style name, layer
        RestClient.post(
          GeoserverService::STYLE_PATH,
          style_definition(name, layer).to_json,
          content_type: "application/json"
        )
        upload_sld name, layer
      end

      def update_style name, layer
        RestClient.put(
          "#{GeoserverService::STYLE_PATH}/#{name}_#{layer.layers}",
          style_definition(name, layer).to_json,
          content_type: "application/json"
        )
        upload_sld name, layer
      end

      def upload_sld name, layer
        RestClient.put(
          "#{GeoserverService::STYLE_PATH}/#{name}_#{layer.layers}",
          style_sld(name, layer),
          content_type: "application/vnd.ogc.sld+xml"
        )
        GeoserverService.reset_cache
      end
    end
  end
end
