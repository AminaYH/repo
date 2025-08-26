# frozen_string_literal: true

# == Schema Information
#
# Table name: layers
#
#  id                                                                                         :bigint           not null, primary key
#  attributions                                                                               :text
#  encoding                                                                                   :string
#  feature_class_name                                                                         :string
#  feature_identifier_attribute(The name of the attribute that uniquely identifies a feature) :string
#  feature_type                                                                               :string
#  filename                                                                                   :string
#  format                                                                                     :string           default("image/png8")
#  geometry_type                                                                              :string
#  geoserver_query(Geoserver query)                                                           :text
#  group_options                                                                              :jsonb
#  groupped_in                                                                                :string
#  import_progress                                                                            :float
#  is_imported                                                                                :boolean          default(FALSE)
#  is_resource                                                                                :boolean          default(FALSE), not null
#  is_visible_by_default                                                                      :boolean          default(TRUE)
#  label_format                                                                               :string
#  layers                                                                                     :text
#  locale                                                                                     :string           default("LATIN1")
#  name                                                                                       :string
#  opacity_by_default                                                                         :float            default(1.0)
#  paint                                                                                      :json
#  parent_filter                                                                              :string
#  projection                                                                                 :string
#  reference_level                                                                            :float
#  reference_type                                                                             :string
#  schema                                                                                     :string
#  source_url                                                                                 :string
#  sql_table                                                                                  :string
#  sql_view                                                                                   :text
#  tiled                                                                                      :boolean          default(TRUE)
#  uuid                                                                                       :uuid             not null
#  version                                                                                    :string           default("1.1.1")
#  workspace                                                                                  :string
#  z_index                                                                                    :integer          default(1)
#  zoom_level                                                                                 :integer
#  created_at                                                                                 :datetime         not null
#  updated_at                                                                                 :datetime         not null
#  forecastable_model_id                                                                      :bigint
#  layer_source_id                                                                            :bigint
#  layer_type_id                                                                              :bigint
#  organisation_id                                                                            :bigint
#  original_layer_id(Original layer)                                                          :bigint
#  reference_id                                                                               :bigint
#
# Indexes
#
#  index_layers_on_forecastable_model_id  (forecastable_model_id)
#  index_layers_on_layer_source_id        (layer_source_id)
#  index_layers_on_layer_type_id          (layer_type_id)
#  index_layers_on_organisation_id        (organisation_id)
#  index_layers_on_original_layer_id      (original_layer_id)
#  index_layers_on_reference              (reference_type,reference_id)
#
# Foreign Keys
#
#  fk_rails_...  (forecastable_model_id => forecastable_models.id)
#  fk_rails_...  (organisation_id => organisations.id)
#  fk_rails_...  (original_layer_id => layers.id)
#

def create_feature_class layer
  klass = layer.generate_feature_class_name
  unless Object.const_defined? klass
    c = Class.new FeatureClass
    Object.const_set klass, c
  end
  klass.constantize.table_name = layer.sql_table_with_schema
  layer.feature_class = klass.constantize
  layer.feature_class.primary_key ||= :ogc_fid
end

def create_feature_table! layer, evaluator
  execute_sql!(
    "
    DROP TABLE IF EXISTS #{layer.sql_table_with_schema}
  "
  )
  Layer.connection.create_table layer.sql_table_with_schema, id: false do |t|
    t.references :layer, index: false
    t.integer :dys_at_value
    t.primary_key :ogc_fid
    t.geometry :geom
    t.string :center
    t.string :bounds
    evaluator.feature_attributes.each do |attr|
      if attr.is_a? String
        t.string attr
      else # i.e. [ 'value', :decimal ]
        t.send attr[1].to_sym, attr[0]
      end
    end
  end
  create_feature_class layer
end

FactoryBot.define do
  factory :layer, class: "Layer" do
    transient do
      feature_attributes { ["name"] }
      feature_values { [] }
      layer_type_name { LayerType::DYNAMIC }
      layer_source_name { "Vector" }
    end

    sequence(:name) { |n| "Layer##{n}" }
    is_imported { true }
    organisation
    projection { "EPSG:???" }
    icon_name { "layer-group" }
    layer_source { LayerSource.find_or_create_by name: layer_source_name }
    layer_type { LayerType.find_or_create_by name: layer_type_name }
    geometry_type { "line" }
    skip_importing_file { true }
    skip_geoserver_management { true }
    shapefile { nil }
    after :create do |layer, evaluator|
      create_feature_table! layer, evaluator
      evaluator.feature_values.each { |values| layer.feature_class.create! values.merge(layer_id: layer.id) }
    end

    trait :with_features do
      transient do
        feature_attributes { %w[name value] }
        feature_values do
          [
            {name: "Feature 1", value: 1, center: "45 2", bounds: "10 10 10 10"},
            {name: "Feature 2", value: 2, center: "45 2", bounds: "10 10 10 10"}
          ]
        end
      end
    end
  end

  factory :layer_with_features, parent: :layer, traits: [:with_features]

  factory :layer_with_dependent_features, parent: :layer, traits: [:with_features] do
    transient do
      feature_attribute { "layer_id" }
      dependency_attribute { "id" }
      dependent_layer { create :layer, :with_features, feature_attributes: [feature_attribute] }
    end
  end

  factory :imported_layer, parent: :layer do
    is_imported { true }
  end

  factory :epci, parent: :layer_with_features do
    name { "EPCI" }
    organisation { Organisation.public_org }
    after :create do |layer|
      execute_sql!(
        "
        DROP TABLE IF EXISTS #{layer.sql_table_with_schema};
      "
      )
      # Simulate shp2pgsql
      execute_sql!(
        "
        CREATE TABLE IF NOT EXISTS #{layer.sql_table_with_schema} (
          ogc_fid                 SERIAL PRIMARY KEY,
          layer_id           INTEGER,
          nom               VARCHAR NULL
        );
        "
      )
      create_feature_class layer
    end
  end

  factory :iris, parent: :layer_with_features do
    name { "IRIS" }
    organisation { Organisation.public_org }
    after :create do |layer|
      execute_sql!(
        "
        DROP TABLE IF EXISTS #{layer.sql_table_with_schema};
      "
      )
      # Simulate shp2pgsql
      execute_sql!(
        "
        CREATE TABLE IF NOT EXISTS #{layer.sql_table_with_schema} (
          ogc_fid                 SERIAL PRIMARY KEY,
          layer_id           INTEGER,
          nom_com              VARCHAR NULL,
          nom_iris              VARCHAR NULL
        );
        "
      )
      create_feature_class layer
    end
  end

  factory :departements, parent: :layer_with_features do
    name { "Départements" }
    organisation { Organisation.public_org }
    after :create do |layer|
      execute_sql!(
        "
        DROP TABLE IF EXISTS #{layer.sql_table_with_schema};
      "
      )
      # Simulate shp2pgsql
      execute_sql!(
        "
        CREATE TABLE IF NOT EXISTS #{layer.sql_table_with_schema} (
          ogc_fid                 SERIAL PRIMARY KEY,
          layer_id           INTEGER,
          nom               VARCHAR NULL
        );
        "
      )
      create_feature_class layer
    end
  end

  factory :stations_layer, class: "Layer" do
    name { "Stations" }
    organisation
    is_imported { true }
    projection { "EPSG:2154" }
    geometry_type { "circle" }
    layer_source
    layer_type
    skip_importing_file { true }
    skip_geoserver_management { true }
    after :build do |layer|
      shapefile = Rails.root.join "spec/files/stations.zip"
      layer.shapefile.attach io: File.open(shapefile), filename: File.basename(shapefile)
    end

    after :create do |layer|
      execute_sql!(
        "
        DROP TABLE IF EXISTS #{layer.sql_table_with_schema}
      "
      )
      # Simulate shp2pgsql
      execute_sql!(
        "
        CREATE TABLE IF NOT EXISTS #{layer.sql_table_with_schema} (
          ogc_fid                 SERIAL PRIMARY KEY,
          layer_id           INTEGER,
          gauging_station_id INTEGER,
          dys_at_value       INTEGER,
          gid                INTEGER,
          wkb_geometry       GEOMETRY,
          name               VARCHAR
        );
      "
      )

      create_feature_class layer
    end
  end

  factory :swimwater_layer, class: "Layer" do
    name { "Baignade" }
    layer_type
    layer_source
    organisation
    projection { "EPSG:2154" }
    geometry_type { "symbol" }
    is_imported { true }
    skip_importing_file { true }
    skip_geoserver_management { true }

    after :create do |layer|
      execute_sql!(
        "
        DROP TABLE IF EXISTS #{layer.sql_table_with_schema};
      "
      )
      # Simulate shp2pgsql
      execute_sql!(
        "
        CREATE TABLE IF NOT EXISTS #{layer.sql_table_with_schema} (
          id                 SERIAL PRIMARY KEY,
          layer_id           INTEGER,
          d0                 BOOLEAN,
          d05                BOOLEAN,
          d1                 BOOLEAN,
          d2                 BOOLEAN,
          wkb_geometry       GEOMETRY NULL,
          site_baign               VARCHAR NULL
        );
        "
      )
      execute_sql!(
        "
        INSERT INTO #{layer.sql_table_with_schema} (layer_id,d0,d05,d1,d2,site_baign)
        VALUES (#{layer.id},true, true, false, false, 'Mon site de baignade')
      "
      )

      create_feature_class layer
    end
  end
  factory :scenario_layer,parent: :layer, class: "Layer" do
    layer_type { LayerType.find_or_create_by name: LayerType::SCENARIO }
    reference {create(:stations_layer).features.first}
    forecastable_model 
    reference_level { Faker::Number.between(from: 0.0, to: 10.0) }
  end
end
  
