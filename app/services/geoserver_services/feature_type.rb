# frozen_string_literal: true

module GeoserverServices
  # This module is used to create, update and delete feature types in Geoserver
  # It is included in GeoserverService
  module FeatureType
    # Filter used in Geoserver to prevent SQL injection on the layer_filter parameter
    LAYER_FILTER_REGEXP = Regexp.new(
      "^" + # Start of string
      "((?!^,|@|'{1}).)*" + # <name>: All characters except a comma (,) or an arobas (@) or a single quote (')
      "@" + # separator between <name> and <value>
      "((?!^,|@|'{1}).)*" +      # <value>
      "((," +                    # May have multiple <name>@<value> pairs
        "((?!^,|@|'{1}).)*" +    # <name>
        "@" + # @
        "((?!^,|@|'{1}).)*" + # <value>
      ")*)" + # end of <name>@<value> pairs
      "$" # End of string
    ).freeze

    def self.included base
      base.extend ClassMethods
    end

    def datastores_url format = nil
      url = ["#{workspace_url}/datastores"]
      url << ".#{format}" if format.present?
      url.join
    end

    def datastore_url format = nil
      url = ["#{datastores_url}/#{GeoserverService::DATASTORE}"]
      url << ".#{format}" if format.present?
      url.join
    end

    def feature_type_exists?
      Rails.logger.debug "Checking if feature type #{@layer.layers} exists"
      result = RestClient.get feature_types_url
      Rails.logger.debug result
      result = JSON.parse result
      Rails.logger.debug result
      result["featureTypes"] &&
        result["featureTypes"]["featureType"] &&
        result["featureTypes"]["featureType"].any? do |ft|
          ft["name"] == @layer.layers
        end
    rescue RestClient::NotFound => error
      Rails.logger.error error.message
      false
    end

    def delete_feature_type!
      Rails.logger.info "Deleting feature type: #{@layer.layers}"
      exists = feature_type_exists?
      Rails.logger.debug "Feature type exists: #{exists}"
      RestClient.delete feature_type_url if exists
    rescue RestClient::NotFound => error
      Rails.logger.error "Feature type not found: #{error.message}"
    end

    def feature_type_url
      "#{workspace_url}/featuretypes/#{@layer.layers}.json"
    end

    def feature_types_url
      "#{workspace_url}/featuretypes.json"
    end

    def create_feature_type! layer_type
      Rails.logger.info "Creating feature type for layer #{@layer.name}"
      RestClient.post(
        feature_types_url,
        feature_type_definition(layer_type.name).to_xml,
        content_type: "application/xml"
      )
    end

    def update_feature_type! layer_type
      Rails.logger.info "Updating feature type for layer #{@layer.name}"
      RestClient.put(
        feature_type_url,
        feature_type_definition(layer_type.name).to_xml,
        content_type: "application/xml"
      )
    rescue RestClient::NotFound
      create_feature_type! layer_type
    end

    # def update_feature_type!
    #   RestClient.put(
    #     feature_type_url,
    #     feature_type_definition.to_xml,
    #     content_type: 'application/xml'
    #   )
    # end

    def feature_type_definition layer_type_name
      name = @layer.layers
      bbox = @layer.feature_class.calculate_bbox

      Nokogiri::XML::Builder.new do |xml|
        xml.featureType do
          xml.name name
          xml.nativeName name
          xml.namespace do
            xml.name @layer.workspace
            xml.href workspace_url(:json)
          end
          xml.title @layer.name
          xml.keywords { ["features", "Keyros", @layer.name].each { |s| xml.string s } }
          xml.srs @layer.projection
          xml.nativeBoundingBox do
            xml.minx bbox.min_x
            xml.maxx bbox.max_x
            xml.miny bbox.min_y
            xml.maxy bbox.max_y
            xml.crs @layer.projection, class: "projected"
          end
          xml.latLonBoundingBox do
            xml.minx bbox.min_x
            xml.maxx bbox.max_x
            xml.miny bbox.min_y
            xml.maxy bbox.max_y
            xml.crs @layer.projection, class: "projected"
          end
          xml.projectionPolicy "FORCE_DECLARED"
          xml.enabled true
          xml.metadata do
            xml.entry key: "JDBC_VIRTUAL_TABLE" do
              xml.virtualTable do
                xml.name name
                xml.sql @layer.geoserver_query
                xml.escapeSql false
                # xml.parameter do
                #   xml.name 'periods'
                #   xml.defaultValue "'[{\"from\":0,\"to\":#{24*60*60}},{\"from\":#{24*60*60},\"to\":#{48*60*60}}]'"
                #   xml.regexpValidator ::Layer::JAVA_PERIODS_REGEXP
                # end
                xml.parameter do
                  xml.name "visible_features"
                  xml.defaultValue "'all'"
                  xml.regexpValidator "^(all|functional_only|dysfunctional_only)$"
                end
                xml.parameter do
                  xml.name "forecast_bulletin_id"
                  xml.defaultValue "1"
                  xml.regexpValidator '^\d+$'
                end
                xml.parameter do
                  xml.name "show_functional"
                  xml.defaultValue "'false'"
                  xml.regexpValidator "^(true|false)$"
                end
                xml.parameter do
                  xml.name "show_static"
                  xml.defaultValue "'true'"
                  xml.regexpValidator "^(true|false)$"
                end
                xml.parameter do
                  xml.name "show_provider"
                  xml.defaultValue "'true'"
                  xml.regexpValidator "^(true|false)$"
                end
                xml.parameter do
                  xml.name "disabled_intervals"
                  xml.defaultValue "[]"
                  xml.regexpValidator '^\[\d[\d,]*\]$'
                end
                if @layer.group_options.present?
                  xml.parameter do
                    xml.name "layer_filter"
                    xml.defaultValue "''"
                    xml.regexpValidator LAYER_FILTER_REGEXP
                  end
                end
                xml.geometry do
                  xml.name @layer.feature_class.geom_attribute
                  xml.type "Geometry"
                  xml.srid @layer.projection_code
                end
                xml.key_column @layer.feature_class.primary_key
              end
            end
            xml.entry 1.year.to_i, key: "cacheAgeMax"
            xml.entry true, key: "cachingEnabled"
          end
          xml.store class: "dataStore" do
            xml.name GeoserverService::DATASTORE
            xml.href datastore_url(:json)
          end
          xml.serviceConfiguration false
          xml.maxFeatures 0
          xml.numDecimals 0
          xml.padWithZeros false
          xml.forcedDecimal false
          xml.overridingServiceSRS false
          xml.skipNumberMatched false
          xml.circularArcPresent false
          xml.attributes { java_attributes xml, layer_type_name }
        end
      end
    end

    def java_attributes xml, layer_type_name
      attribute_definition xml, name: @layer.feature_class.geom_attribute, type: :geometry
      attribute_definition(
        xml,
        name: @layer.feature_class.primary_key,
        type: :integer,
        min_occurs: 1,
        nillable: false
      )

      if @layer.layer_style.present?
        @layer.layer_style.used_attributes_with_type.each do |attr, attr_type|
          attribute_definition xml, name: attr, type: attr_type
        end
      end

      if @layer.group_options.present?
        @layer.group_options.each do |group_option|
          attribute_definition xml, name: group_option.to_s, type: :string
        end
      end
      return unless layer_type_name == "dynamic"

      attribute_definition xml, name: "will_dys_in", type: :integer
      attribute_definition xml, name: "interval_disabled", type: :boolean
      attribute_definition xml, name: "disabled_intervals", type: :string
      attribute_definition xml, name: "is_functional", type: :boolean
      attribute_definition xml, name: "is_overridden", type: :boolean
    end

    def attribute_definition xml, values
      values.symbolize_keys!
      fail "name required" if values[:name].blank?

      xml.attribute do
        xml.name values[:name]
        xml.minOccurs values[:min_occurs] || 0
        xml.maxOccurs values[:max_occurs] || 1
        xml.nillable values[:nillable].nil? ? true : values[:nillable]
        xml.binding to_java_attribute(values[:type])
      end
    end

    def to_java_attribute type
      case type.to_sym
        when :boolean then "java.lang.Boolean"
        when :integer then "java.lang.Integer"
        when :geometry then "org.locationtech.jts.geom.MultiPolygon"
        else "java.lang.String"
      end
    end

    module ClassMethods
      def to_layer_attribute_definition xml, attr
        xml.attribute do
          xml.name attr.attribute_name
          xml.minOccurs 0
          xml.maxOccurs 1
          xml.nillable true
          xml.binding attr.java_type
        end
      end
    end
  end
end
