# frozen_string_literal: true

# == Schema Information
#
# Table name: feature_public_displays
#
#  id             :bigint           not null, primary key
#  attribute_name :string           not null
#  column_name    :jsonb            not null
#  feature_type   :string
#  include_path   :jsonb            not null
#  layer_type     :string           not null
#  null_value     :string
#  position       :integer          not null
#  public_name    :string           not null
#  searchable     :boolean
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  layer_id       :bigint           not null
#
# Indexes
#
#  index_feature_public_displays_on_layer_type_and_layer_id  (layer_type,layer_id)
#
require "rails_helper"

RSpec.describe FeaturePublicDisplay, :features, type: :model do
  describe "#sql_select" do
    let(:layer) { create :layer }
    let(:feature_public_display) { create :feature_public_display, layer: }

    it "returns the correct sql select" do
      expect(feature_public_display.sql_select).to eq(
        "#{feature_public_display.column_name} AS #{feature_public_display.attribute_name.downcase}"
      )
    end
  end

  describe "public values" do
    let(:layer) { create :layer, feature_attributes: ["name"] }
    let :feature_public_display do
      create :feature_public_display,
             layer:,
             public_name: "Public name",
             column_name: "name",
             attribute_name: "sql_name_alias"
    end
    let(:feature) { layer.feature_class.create! layer_id: layer.id, name: "My name" }
    let(:evaluator) { create :layer_feature_evaluator }
    let(:estimator) { create :forecast_bulletin }
    let :result_registering do
      create :result_registering, forecast_bulletin: estimator, layer_feature_evaluator: evaluator
    end

    describe ".public_values" do
      before do
        feature_public_display
        feature.feature_results.create!(
          estimated_by: estimator,
          evaluated_by: evaluator,
          result_registering:,
          value_at: Time.zone.now,
          is_functional: false
        )
      end

      it "returns the correct value" do
        expect(described_class.public_values(feature, estimator)).to eq(
          [{name: "Public name", value: "My name", order: 1}]
        )
      end
    end

    describe "#public_value" do
      context "when attribute is from a feature" do
        before do
          feature.feature_results.create!(
            estimated_by: estimator,
            evaluated_by: evaluator,
            result_registering:,
            value_at: Time.zone.now,
            is_functional: false
          )
        end

        it "returns the correct value" do
          expect(feature_public_display.public_value(feature, estimator)).to eq(
            {name: "Public name", value: "My name", order: 1}
          )
        end
      end

      context "when attribute is from a feature result" do
        let :feature_public_display do
          create :feature_public_display,
                 layer:,
                 public_name: "Public Foo",
                 column_name: "feature_results.details->>'bar'",
                 include_path: [:feature_results],
                 attribute_name: "sql_foo_alias"
        end

        before do
          create :feature_result,
                 details: {bar: 2},
                 feature:,
                 estimated_by: estimator,
                 evaluated_by: evaluator,
                 result_registering:
        end

        it "returns the correct value" do
          expect(feature_public_display.public_value(feature, estimator)).to eq(
            {name: "Public Foo", value: "2", order: 1}
          )
        end
      end
    end
  end
end
