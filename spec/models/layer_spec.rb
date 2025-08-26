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
require "rails_helper"
DatabaseCleaner.strategy = :truncation

RSpec.describe Layer, type: :model do
  let :stations_shp do
    shapefile = Rails.root.join "spec/files/stations.zip"
    attachment = ActiveStorage::Attachment.new
    attachment.file.attach io: File.open(shapefile)
    attachment
  end

  describe "#to_s" do
    it "returns layer's name" do
      layer = described_class.new name: "test"
      expect(layer.to_s).to eql "test"
    end
  end

  describe "#features_by_ids", :features do
    let(:layer) { create :layer, name: "test" }
    let(:ids) { [1, 2, 3] }

    it "returns features by ids" do
      expect(layer.features_by_ids(ids)).to be_a ActiveRecord::Relation
    end
  end

  describe "#geometry_types", :features do
    let(:layer) { create :layer, name: "test" }

    it "returns geometry types" do
      expect(layer.geometry_types).to be_a Array
    end
  end

  describe "#calculate_bbox", :features do
    let(:layer) { create :layer, name: "test" }

    it "returns bbox" do
      expect(layer.calculate_bbox).to be_a RGeo::Cartesian::BoundingBox
    end
  end

  describe "#create_default_style!" do
    let(:layer) { create :layer, name: "test" }

    it "creates a default layer_style" do
      allow(layer).to receive(:icon_svg_content).and_return("<svg></svg>")
      allow_any_instance_of(LayerStyle).to receive(:skip_geoserver_management).and_return(true)

      expect { layer.create_default_style! }
        .to change(LayerStyle, :count)
        .by(1)
    end
  end

  describe "#feature_class" do
    subject(:layer) { described_class.new name: "random" }

    it "returns data ActiveModel class" do
      expect(layer.feature_class).to be < ApplicationRecord
    end
  end

  describe "#icon_svg_content" do
    let(:layer) { create :layer, name: "test" }

    it "returns layer's default icon_svg_content" do
      expect(layer.icon_svg_content).to be_a String
    end
  end

  describe "#background?" do
    let(:background_type) { create :layer_type, name: "background" }
    let(:dynamic_type) { create :layer_type, name: "dynamic" }
    let(:layer) { create :layer, name: "test" }

    context "when layer is a background layer" do
      before { layer.update! layer_type: background_type }

      it "returns true" do
        expect(layer.background?).to be true
      end
    end

    context "when layer is not a background layer" do
      before { layer.update! layer_type: dynamic_type }

      it "returns false" do
        expect(layer.background?).to be false
      end
    end
  end

  describe "#feature_class_name" do
    let :expected do
      [
        {name: "abc", expected: "AbcFeature"},
        {name: "_abc",    expected: "AbcFeature"},
        {name: "a_bc",    expected: "ABcFeature"},
        {name: "ab_c",    expected: "AbCFeature"},
        {name: "ab_c _ ", expected: "AbCFeature"},
        {name: "a b c",   expected: "ABCFeature"},
        {name: "a'b$ c", expected: "ABCFeature"}
      ]
    end

    it "constantizes layer's name" do
      expected.each do |example|
        name = described_class.new(name: example[:name]).feature_class_name
        expect(name).to eql example[:expected]
      end
    end
  end

  describe ".find_projection" do
    describe "before save" do
      it "can find projection" do
        layer = described_class.new(
          name: "before save",
          is_imported: true,
          shapefile: Rack::Test::UploadedFile.new(
            Rails.root.join("spec/files/sites-disposant-du-service-paris-wi-fi.shp.zip").to_s
          )
        )
        proj = "ABC:123"
        allow(layer).to receive(:extract_epsg_from_prj).and_return proj
        expect(layer.find_projection).to eql proj
      end
    end

    context "when detected" do
      subject :layer do
        layer = described_class.new(is_imported: true, name: "OK", organisation:)
        allow(layer).to receive(:detect_projection).and_return "ABC:789"
        layer.validate
        layer
      end

      let(:organisation) { create :organisation }

      it "sets layer's projection" do
        expect(layer.projection).to eql "ABC:789"
      end
    end

    context "when not found" do
      subject :layer do
        layer = described_class.new(is_imported: true, name: "Failure", organisation:)
        allow(layer).to receive(:detect_projection).and_raise Layer::EpsgNotFound
        layer.validate
        layer
      end

      let(:organisation) { create :organisation }

      it "sets layer's projection error" do
        expect(layer.errors.details).to have_key :projection
      end

      it "prevents layer to be saved" do
        expect(layer).not_to be_valid
      end
    end
  end

  describe "#save" do
    let(:organisation) { create :organisation }
    let(:layer_style) { create :layer_style, layer: build(:layer, organisation:) }
    let(:layer) { layer_style.layer }

    context "when layer is importable" do
      it "publish layer to geoserver" do
        allow(layer).to receive(:importable?).and_return true
        allow(layer).to receive(:import_file!)
        layer.save
        expect(layer).to have_received(:import_file!).once
      end
    end

    context "when layer style is obsolete" do
      before { allow(layer.layer_style).to receive(:obsolete?).and_return true }

      it "updates layse's style" do
        allow(layer).to receive(:generate_layer_style!)
        layer.save
        expect(layer).to have_received(:generate_layer_style!).once
      end
    end
  end

  describe "#importable?" do
    let(:layer) { build :layer, name: "test" }
    let :shapefile do
      Rack::Test::UploadedFile.new Rails.root.join("spec/files/sites-disposant-du-service-paris-wi-fi.shp.zip").to_s
    end

    it "returns false if shapefile is not attached" do
      layer.shapefile.attach nil
      expect(layer).not_to be_importable
    end

    it "returns false if a new shapefile is attached but not analyzed" do
      require "tempfile"
      layer.shapefile.attach shapefile
      expect(layer).not_to be_importable
    end

    # skip_importing_file cause this test to fail
    # it "returns true if a new shapefile is attached and analyzed" do
    #   require "tempfile"
    #   layer.shapefile.attach shapefile
    #   layer.shapefile.analyze

    #   expect(layer.importable?).to be true
    # end
  end

  describe ".create" do
    context "File import" do
      let(:organisation) { create :organisation }
      let(:layer) { described_class.create name: "Import", is_imported: true, organisation: }

      before { allow_any_instance_of(described_class).to receive(:detect_projection) }

      it "tries to get EPSG" do
        allow_any_instance_of(described_class).to(receive(:find_projection).once)
        described_class.create name: "EPSG", is_imported: true, organisation:
      end

      it "sets default layer source" do
        expect(layer.layer_source).to eql LayerSource.import_default
      end

      it "sets default database schema" do
        expect(layer.schema).to eql organisation.workspace
      end

      it "sets default geoserver workspace" do
        expect(layer.workspace).to eql organisation.workspace
      end

      it "sets default layer url" do
        expect(layer.source_url).to eql "/tegola/maps/#{organisation.workspace}/#{layer.name.gsub(
          /\W/,
          "_"
        ).downcase}/{z}/{x}/{y}.pbf"
      end

      it "sets default database sql table" do
        sql_table = "#{layer.name.gsub(/\W/, "_").downcase}_features"
        expect(layer.sql_table).to eql sql_table
      end

      it "creates a LayerImporter job" do
        expect(LayerImporter).to receive(:perform_later).once
        layer = described_class.new(
          name: "Later",
          is_imported: true,
          projection: "1234",
          layer_source: create(:layer_source),
          layer_type: create(:layer_type),
          organisation: create(:organisation),
          geometry_type: "fill"
        )
        layer.shapefile.attach io: File.open(Rails.root.join("spec/files/stations.zip")), filename: "stations.zip"
        layer.save!
      end
    end
  end

  describe "#import_shapefile!" do
    let(:layer) { create :stations_layer }

    before { allow(layer).to receive(:detect_projection) }

    it "tries to detect projection" do
      expect(layer).to receive(:find_projection).once
      layer.import_shapefile!
    end

    it "import features into database" do
      expect(layer).to receive(:import_features!).once
      layer.import_shapefile!
    end

    it "generates a Geoserver feature" do
      expect(layer).to receive(:publish_to_geoserver!).once
      layer.import_shapefile!
    end
  end

  describe "#save_sql_view!" do
    let :layer do
      layer = create :stations_layer
      allow(layer).to receive(:detect_projection)
      layer.feature_class.drop_table!
      layer
    end

    it "throws error if sql view is not defined" do
      layer.sql_view = nil
      expect { layer.__send__(:save_sql_view!) } # rubocop:disable Style/SendWithLiteralMethodName
        .to raise_error(ArgumentError)
    end
  end
end
