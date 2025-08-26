# frozen_string_literal: true

module GeoserverServices
  class LayerGroup
    attr_accessor :layer_aggregation

    def initialize layer_aggregation
      self.layer_aggregation = layer_aggregation
    end

    EmptyLayerGroupException = Class.new StandardError

    def generate_layer_group!
      if layer_group_exists?
        update_layer_group!
      else
        create_layer_group!
      end
    end

    def create_layer_group!
      RestClient.post layer_groups_url, layer_group_definition.to_xml, content_type: "application/xml"
    end

    def update_layer_group!
      RestClient.put layer_group_url, layer_group_definition.to_xml, content_type: "application/xml"
    end

    def layer_group_definition
      geoserver_layers = layer_aggregation.layers.filter_map(&:geoserver_definition).uniq
      fail EmptyLayerGroupException, "No geoserver layers found" if geoserver_layers.empty?

      bbox = layer_aggregation.calculate_bbox

      Nokogiri::XML::Builder.new do |xml|
        xml.layerGroup do
          xml.name layer_aggregation.name
          xml.title layer_aggregation.title
          xml.mode "SINGLE"
          xml.publishables "xmlns:atom": "http://www.w3.org/2005/Atom" do
            geoserver_layers.each do |geoserver_layer|
              xml.published type: "layer" do
                xml.name geoserver_layer["name"]
                xml["atom"].link(
                  href: GeoserverServices::Layer.layer_internal_url("xml"),
                  rel: "alternate",
                  type: "application/xml"
                )
              end
            end
          end
          xml.styles "xmlns:atom": "http://www.w3.org/2005/Atom" do
            # Layer group must have the same number of styles than layers
            layer_aggregation.layers.each do |layer|
              xml.style do
                xml.name layer.layer_style.geoserver_style_name
                xml["atom"].link(
                  href: "#{GeoserverService::STYLE_PATH}/#{layer.layer_style.geoserver_style_name}.xml",
                  rel: "alternate",
                  workspace: GeoserverService::WORKSPACE,
                  type: "application/xml"
                )
              end
            end
          end
          xml.bounds do
            xml.minx bbox.min_x
            xml.miny bbox.min_y
            xml.maxx bbox.max_x
            xml.maxy bbox.max_y
            xml.crs layer_aggregation.projections
          end
        end
      end
    end

    def delete_layer_group! url = nil
      return unless layer_group_exists?

      RestClient.delete(url || layer_group_url)
    end

    def get_layer_group
      result = RestClient.get layer_groups_url
      layer_groups = JSON.parse(result)["layerGroups"]["layerGroup"]
      layer_groups&.find { |layer_group| layer_group["name"] == layer_aggregation.name }
    end

    def layer_group_exists?
      get_layer_group.present?
    end

    def layer_groups_url
      "#{GeoserverService::BASE_URL}/workspaces/#{GeoserverService::WORKSPACE}/layergroups.json"
    end

    def layer_group_url
      "#{GeoserverService::BASE_URL}/workspaces/#{GeoserverService::WORKSPACE}/layergroups/#{CGI.escape layer_aggregation.name}.json"
    end

    module ClassMethods
    end
  end
end
