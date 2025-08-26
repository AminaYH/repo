# frozen_string_literal: true
# == Schema Information
#
# Table name: feature_dependency_configs
#
#  id                   :integer          not null, primary key
#  layer_id             :integer          not null
#  dependency_id        :integer          not null
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  feature_attribute    :string
#  dependency_attribute :string
#
# Indexes
#
#  index_feature_dependency_configs_on_dependency_id  (dependency_id)
#  index_feature_dependency_configs_on_layer_id       (layer_id)
#

require "rails_helper"

RSpec.describe FeatureDependencyConfig, type: :model do
  let(:layer) { create :layer_with_features, name: "layer" }
  let(:dependency) { create :layer_with_features, name: "dependency" }
  let :config do
    create :feature_dependency_config,
           layer_id: layer.id,
           feature_attribute: :name,
           dependency:,
           dependency_attribute: :name
  end

  after do
    config.destroy
    layer.destroy
    dependency.destroy
  end

  describe "#dependencies", :features do
    let(:dependency_feature) { layer.features.first }
    let(:dependent_feature) { dependency.features.first }

    it "throws an error if no argument is given" do
      expect { config.dependencies }
        .to raise_error(ArgumentError)
    end

    it "throws an error if the argument is not a Feature" do
      expect { config.dependencies "not a feature" }
        .to raise_error(ArgumentError)
    end

    it "returns the dependencies of the dependent feature" do
      expect(config.dependencies(dependent_feature).to_a).to eql([dependency_feature])
    end

    it "returns an ActiveRecord::Relation" do
      expect(config.dependencies(dependent_feature)).to be_a(ActiveRecord::Relation)
    end
  end

  describe "#to_graph_model", skip: Settings.v1 do
    let :expected_json do
      {
        feature: {
          type: layer.feature_collection_name,
          attributeName: "properties.#{config.feature_attribute}"
        },
        dependency: {
          type: dependency.feature_collection_name,
          attributeName: "properties.#{config.dependency_attribute}"
        },
        _key: config.id.to_s
      }
    end

    it "generates JSON" do
      expect(config.to_graph_model).to eql(expected_json)
    end
  end

  describe ".save", :features do
    it "applies the config", skip: Settings.v1 do
      allow(config).to receive(:apply!)
      config.update updated_at: Time.zone.now, ignore_graph_db: false
      expect(config).to have_received(:apply!)
    end

    it "validates that attributes exist" do
      config.feature_attribute = "inexistant"
      config.validate
      expect(config.errors.details[:feature_attribute]).to(
        include(
          error: "Attribute #{config.feature_attribute} does not exist on \
#{config.layer.feature_class}. \
Attributes are #{config.layer.feature_class.column_names}"
        )
      )
    end

    context "indexes management" do
      before do
        Layer.connection.indexes("layers").each { |index| Layer.connection.remove_index "layers", name: index.name }
      end

      it "update indexes on update" do
        allow(config).to receive(:update_indexes!)
        config.update! updated_at: Time.zone.now, ignore_graph_db: true
        expect(config).to have_received(:update_indexes!)
      end

      it "remove old indexes on layer if attribute changed" do
        allow(config).to receive(:drop_feature_index!)
        config.update! feature_attribute: "ogc_fid", dependency_attribute: "ogc_fid"
        expect(config).to have_received(:drop_feature_index!)
      end

      it "remove old indexes on dependency if attribute changed" do
        allow(config).to receive(:drop_dependency_variable_index!)
        config.update! feature_attribute: "ogc_fid", dependency_attribute: "ogc_fid"
        expect(config).to have_received(:drop_dependency_variable_index!)
      end
    end

    describe "#create_indexes!", :features do
      it "creates index on layer" do
        allow(config).to receive(:create_feature_index!)
        config.create_indexes!
        expect(config).to have_received(:create_feature_index!)
      end

      it "creates index on dependency" do
        allow(config).to receive(:create_dependency_variable_index!)
        config.create_indexes!
        expect(config).to have_received(:create_dependency_variable_index!)
      end
    end

    describe "#create_feature_index!", :features do
      it "creates index on layer" do
        config.feature_attribute = "layer_id"
        config.create_feature_index!

        expect(
          layer.feature_class.connection.index_exists?(
            config.layer.feature_class.table_name,
            config.feature_attribute
          )
        ).to be true
      end
    end

    describe "#create_dependency_variable_index!", :features do
      it "creates index on dependency" do
        config.dependency_attribute = "layer_id"
        config.create_dependency_variable_index!
        expect(
          config.class.connection.index_exists?(
            config.dependency.feature_class.table_name,
            config.dependency_attribute
          )
        ).to be true
      end
    end
  end
end
