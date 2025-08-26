# frozen_string_literal: true

module GeoserverServices
  module Layer
    def self.included base
      base.extend ClassMethods
    end

    def generate_layer!
      return if @layer.skip_geoserver_management

      # if feature_type_exists?
      #   Rails.logger.debug("Layer #{@layer.name} already exists in geoserver")
      #   # To be sure ...
      #   delete_layer!
      #   delete_feature_type!

      #   # TODO: Temporary remove to any layer group
      # end
      # create_feature_type!(@layer.layer_type)
      # # TODO: Re-insert layer to its layer group

      if feature_type_exists?
        delete_layer!
        delete_feature_type!
        create_feature_type! @layer.layer_type

        Rails.logger.debug "Layer #{@layer.name} already exists in geoserver, updating it"
        update_feature_type! @layer.layer_type
      else
        Rails.logger.debug "Layer #{@layer.name} doesn't exist in geoserver, creating it"
        create_feature_type! @layer.layer_type
      end
      cache_layer!
      set_layer_default_style if @layer.layer_style
    end

    # @description: Deletes the layer from geoserver
    # @return [Boolean] true if the layer was deleted, false otherwise
    # @return [nil] if the layer was not found
    # @return [nil] if layer#skip_geoserver_management is true
    def delete_layer!
      return if @layer.skip_geoserver_management

      Rails.logger.info "Deleting layer: #{@layer.name}"
      RestClient.delete layer_url if layer_exists?
      delete_feature_type! if feature_type_exists?
    rescue RestClient::NotFound => error
      Rails.logger.error error.message
    end

    # Geoserver's layer definition
    # @return [Hash] The layer definition
    # @return [nil] If the layer doesn't exist
    #
    # @example
    # {"name"=>"primarysubstation",
    #   "type"=>"VECTOR",
    #   "defaultStyle"=>
    #    {"name"=>"topp:dynamic_primarysubstation",
    #     "workspace"=>"topp",
    #     "href"=>
    #      "http://geoserver:8080/geoserver/rest/workspaces/topp/styles/dynamic_primarysubstation.json"},
    #   "styles"=>
    #    {"@class"=>"linked-hash-set",
    #     "style"=>
    #      [{"name"=>"topp:dynamic_primarysubstation",
    #        "workspace"=>"topp",
    #        "href"=>
    #         "http://geoserver:8080/geoserver/rest/workspaces/topp/styles/dynamic_primarysubstation.json"}]},
    #   "resource"=>
    #    {"@class"=>"featureType",
    #     "name"=>"topp:primarysubstation",
    #     "href"=>
    #      "http://geoserver:8080/geoserver/rest/workspaces/topp/datastores/postgis_datastore/featuretypes/primarysubstation.json"},
    #   "queryable"=>true,
    #   "opaque"=>false,
    #   "attribution"=>{"logoWidth"=>0, "logoHeight"=>0}}
    def layer_definition
      result = RestClient.get layer_url
      definition = JSON.parse result
      Rails.logger.debug "Layer definition: #{definition}"
      definition["layer"]
    rescue RestClient::NotFound
      Rails.logger.debug "Layer #{@layer.name} doesn't exist in geoserver at #{layer_url}"
      nil
    end

    # Check if layer exists on Geoserver
    # @return [Boolean]
    def layer_exists?
      layer_definition.present?
    rescue RestClient::NotFound
      false
    end

    # Geoserver's URL of all layers into the namespace
    def layers_url
      self.class.layers_url
    end

    def self.layers_url
      "#{GeoserverService::BASE_URL}/workspaces/#{GeoserverService::WORKSPACE}/layers.json"
    end

    # Geoserver's layer URL
    def layer_url extension = "json"
      "#{GeoserverService::BASE_URL}/layers/#{@layer.layers}.#{extension}"
    end

    # @description Returns the layer's internal url
    # @param [String] extension The extension of the url
    # @return [String] The layer's internal url
    def layer_internal_url extension = "json"
      self.class.layer_internal_url extension, @layer.layers
    end

    # Geoserver's layer URL
    def self.layer_internal_url extension = "json", layer_name
      Rails.logger.debug "Getting layer #{layer_name} internal url"
      result = RestClient.get layers_url
      url = nil

      JSON.parse(result)["layers"]["layer"].each do |layer|
        url = layer["href"] if layer["name"] == layer_name
        return url.gsub(/json$/, extension) if url
      end
      nil
    rescue RestClient::NotFound
      Rails.logger.debug "Layer #{layer_name} doesn't exist in geoserver at #{layers_url}"
      nil
    end

    # @description: Returns the layer's geoserver style definition
    # @return [Hash] The layer's style definition
    def layer_style_config
      sld_style = @layer.layer_style.geoserver_style_name
      {
        defaultStyle: {
          name: sld_style,
          enabled: true,
          workspace: GeoserverService::WORKSPACE,
          href: "#{GeoserverService::STYLE_PATH}/#{sld_style}.json"
        }
      }.freeze
    end

    # @description: Sets the layer's default style
    # @return [RestClient::Response] The response from geoserver
    def set_layer_default_style
      result = RestClient.get layer_url
      fail "Layer not found" unless result.code == 200

      layer_config = JSON.parse(result)["layer"].symbolize_keys
      new_config = layer_config.clone.merge! layer_style_config
      Rails.logger.info "Updating layer #{@layer.name} with style #{new_config}"
      query = RestClient.put(layer_url, {layer: new_config}.to_json, content_type: "application/json")
      Rails.logger.info "Layer #{@layer.name} updated with style #{new_config}"
      Rails.logger.info query
      query
    end

    def ensure_projection_exist!
      return true if @layer.projection?

      proj = @layer.find_projection
      fail "Projection needed" if proj.blank?

      @layer.update_column :projection_epsg_id, proj.id
    end

    def ensure_geometry_exists!
      return true if @layer.feature_class.geom_attribute.present?

      fail "Geometry attribute not found"
    end

    module ClassMethods
    end
  end
end
