# frozen_string_literal: true

module GeoserverServices
  module GeoWebCache
    def self.included base
      base.extend ClassMethods
    end

    # The GeoWebCache url
    # @return [String] The GeoWebCache url
    def gwc_base_url
      "#{GeoserverService::GEOSERVER_URL}/gwc/rest"
    end

    # The GeoWebCache's URL of all layers into the namespace
    # @return [String]
    def layer_cache_url
      "#{GeoserverService::GEOSERVER_URL}/gwc/rest/layers/#{@layer.geoserver_full_name}.json"
    end

    # Checks if the layer cache exists
    # @return [Boolean] True if the layer cache exists, false otherwise
    def layer_cache_exists?
      result = RestClient.get "#{gwc_base_url}/layers.json"
      JSON.parse(result).include?(@layer.geoserver_full_name.to_s)
    end

    # Retrieves the cache configuration for a layer
    # @return [Hash] the cache configuration
    # @example
    #  {
    #    "name"=>"topp:tasmania_roads",
    #    "mimeFormats"=>{"string"=>["image/png", "image/jpeg"]},
    #    "gridSubsets"=>{"string"=>["EPSG:4326", "EPSG:900913"]},
    #    "enabled"=>true,
    #    "metaWidthHeight"=>{"int"=>[4, 4]},
    #    "gutter"=>{"int"=>[0, 0]},
    #    "expireCache"=>0,
    #    "expireClients"=>0,
    #    "parameters"=>{"entry"=>[{"string"=>"STYLES", "string"=>"default"}]},
    #    "mimeFormats"=>{"string"=>["image/png", "image/jpeg"]},
    #    "gridSubsets"=>{"string"=>["EPSG:4326", "EPSG:900913"]},
    # }
    def layer_cache_config
      result = RestClient.get layer_cache_url
      JSON.parse(result)["GeoServerLayer"].symbolize_keys
    rescue RestClient::InternalServerError => error
      Rails.logger.error error.message
      nil
    end

    # Caches the layer in GeoWebCache
    # @return [Boolean] true if the layer was cached successfully
    # @return [Boolean] false if the layer was not cached successfully
    def cache_layer!
      return if @layer.skip_geoserver_management

      Rails.logger.info "Caching layer: #{@layer.layers}"
      query = RestClient.put layer_cache_url, layer_cache_definition.to_xml, content_type: "application/xml"
      Rails.logger.info query.body
      true
    rescue RestClient::InternalServerError => error
      Rails.logger.error error.message
      false
    end

    # Deletes the layer from the GeoWebCache
    # @return [Boolean] true if the layer was deleted, false otherwise
    # @raise [RestClient::InternalServerError] if the layer does not exist
    def delete_layer_cache!
      fail "Layer does not exist in GeoWebCache" unless layer_cache_exists?

      Rails.logger.info "Deleting cache for layer: #{@layer.layers}"
      RestClient.delete layer_cache_url
      true
    rescue RestClient::InternalServerError => error
      Rails.logger.error error.message
      false
    end

    # The cache definition for a layer
    # @return [Nokogiri::XML::Builder] the cache definition
    # @example
    # <?xml version="1.0" encoding="UTF-8"?>
    # <GeoServerLayer>
    #   <name>topp:tasmania_roads</name>
    #   <mimeFormats>
    #     <string>image/png</string>
    #     <string>image/jpeg</string>
    #   </mimeFormats>
    #   <gridSubsets>
    #     <string>EPSG:4326</string>
    #     <string>EPSG:900913</string>
    #   </gridSubsets>
    #   <enabled>true</enabled>
    #   <metaWidthHeight>
    #     <int>4</int>
    #     <int>4</int>
    #   </metaWidthHeight>
    #   <gutter>
    #     <int>0</int>
    #     <int>0</int>
    #   </gutter>
    #   <expireCache>0</expireCache>
    #   <expireClients>0</expireClients>
    #   <parameters>
    #     <entry>
    #       <string>STYLES</string>
    #       <string>default</string>
    #     </entry>
    #   </parameters>
    # </GeoServerLayer>
    def layer_cache_definition
      Nokogiri::XML::Builder.new do |xml|
        xml.GeoServerLayer do
          xml.enabled true
          xml.inMemoryCached true
          xml.name @layer.geoserver_full_name.to_s

          xml.mimeFormats { xml.string "image/png8" }
          xml.gridSubsets do
            xml.gridSubset do
              xml.gridSetName "EPSG:900913"
              xml.coords do
                xml.double 43_675.733961372374
                xml.double 6_115_926.495514469
                xml.double 385_480.1701680904
                xml.double 6_371_117.807808769
              end
            end
          end

          xml.metaWidthHeight do
            xml.int 4
            xml.int 4
          end
          xml.expireCache 0
          xml.expireClient 0

          xml.parameterFilters do
            xml.regexParameterFilter do
              xml.key "VIEWPARAMS"
              xml.defaultValue ""
              xml.normalize do
                xml.case "LOWER"
                xml.locale ""
              end
              xml.regex ".*"
            end
            xml.styleParameterFilter do
              xml.key "STYLES"
              xml.defaultValue ""
            end
          end

          xml.gutter 0
        end
      end
    end

    # Clears the cache for a layer in GeoWebCache for a given forecast bulletin
    # The results_updated_at is used to invalidate the cache based on the previous
    # result evaluation for the given bulletin.
    #
    # @param [ForecastBulletin] forecast_bulletin the forecast bulletin
    # @param [Time] results_updated_at the time the results were updated
    # @return [Boolean] true if the cache was cleared successfully, false otherwise
    def clear_forecast_cache! forecast_bulletin, results_updated_at
      return if @layer.skip_geoserver_management

      layer_name = @layer.geoserver_full_name
      cache_timestamp = results_updated_at.to_i
      Rails.logger.info "Clearing forecast cache for layer #{layer_name} #{forecast_bulletin.name} @ #{cache_timestamp}"
      [true, false].each do |show_functional|
        params = {
          threadCount: 1,
          type: "truncate",
          gridSetId: "EPSG:900913",
          tileFormat: "image/png8",
          zoomStart: 0,
          zoomStop: 15,
          parameter_STYLES: layer_name,
          parameter_VIEWPARAMS: "forecast_bulletin_id:#{forecast_bulletin.id};show_functional:#{show_functional};evaluationsCompletedAt:#{cache_timestamp}",
          minX: "",
          minY: "",
          maxX: "",
          maxY: ""
        }
        RestClient.post "#{gwc_base_url}/seed/#{layer_name}", params.to_query
      end
    end

    module ClassMethods
    end
  end
end
