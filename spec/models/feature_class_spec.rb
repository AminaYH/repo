# frozen_string_literal: true

require "rails_helper"

RSpec.describe FeatureClass do
  describe "#dependencies", :features do
    let(:layer) { create :layer_with_features, name: "parent" }
    let(:dependency) { create :layer_with_features, name: "child" }
    let(:feature_class) { layer.feature_class }

    before { create :feature_dependency_config, layer_id: layer.id, dependency: }

    it "returns an array of dependencies" do
      expect(feature_class.last.dependencies).to be_an(Array)
    end

    it "returns the dependencies" do
      dependency.features.each_with_index do |feature, index|
        expect(feature.dependencies).to include(layer.features[index])
      end
    end
  end

  describe "#with_forecast", :features do
    let(:layer) { create :layer_with_features }
    let(:forecast_bulletin) { create :forecast_bulletin }
    let(:result_registering) { create :result_registering, forecast_bulletin: }
    let(:feature) { layer.features.first }
    let :feature_result do
      create :feature_result,
             result_registering_id: result_registering.id,
             estimated_by: forecast_bulletin,
             value_at: Time.current + 1.day,
             feature:
    end

    context "with a functionnal result registering and no override" do
      it "is functional" do
        feature_result.update! is_functional: true

        expect(feature.with_forecast(forecast_bulletin, layer).dynamic_properties.first.is_functional).to be true
      end

      it "dysfunctions in infinity" do
        feature_result.update! is_functional: true

        expect(feature.with_forecast(forecast_bulletin, layer).dysfunctions_in).to eq(1 / 0.0)
      end
    end

    context "with an immediate dysfunctionment and no override" do
      it "dysfunctions in 0 seconds" do
        feature_result.update! is_functional: false, value_at: Time.zone.now

        expect(feature.with_forecast(forecast_bulletin, layer).dysfunctions_in.to_i).to be_within(1).of(0)
      end

      it "is not functional" do
        feature_result.update! is_functional: false, value_at: Time.zone.now

        expect(feature.with_forecast(forecast_bulletin, layer).dynamic_properties.first.is_functional).to be false
      end
    end

    context "with a dysfunctionment in 24 hours and no override" do
      it "dysfunctions in 24 hours" do
        feature_result.update! is_functional: false, value_at: Time.current + 24.hours

        expect(
          feature.with_forecast(forecast_bulletin, layer).dysfunctions_in.to_i
        ).to be_within(5).of(24.hours.to_i)
      end

      it "is not functional" do
        feature_result.update! is_functional: false, value_at: Time.current + 24.hours

        expect(feature.with_forecast(forecast_bulletin, layer).dynamic_properties.first.is_functional).to be false
      end
    end

    context "with a dysfunctionment in 48 hours and no override" do
      it "dysfunctions in 48 hours" do
        feature_result.update! is_functional: false, value_at: Time.current + 48.hours

        expect(
          feature.with_forecast(forecast_bulletin, layer).dysfunctions_in.to_i
        ).to be_within(1).of(48.hours.to_i)
      end

      it "is not functional" do
        feature_result.update! is_functional: false, value_at: Time.current + 48.hours

        expect(feature.with_forecast(forecast_bulletin, layer).dynamic_properties.first.is_functional).to be false
      end
    end

    context "with a functional result registering and a not functional override" do
      before do
        feature_result.update! is_functional: true

        create :feature_result_override, feature_result:, is_functional: false
      end

      it "is not functional" do
        expect(feature.with_forecast(forecast_bulletin, layer).dynamic_properties.first.is_functional).to be false
      end

      it "dysfunctions now" do
        expect(feature.with_forecast(forecast_bulletin, layer).dysfunctions_in).to eq(0)
      end
    end

    context "with a dysfunctional result registering and a functional override" do
      before do
        feature_result.update! is_functional: false

        create :feature_result_override, feature_result:, is_functional: true
      end

      it "is functional" do
        expect(feature.with_forecast(forecast_bulletin, layer).dynamic_properties.first.is_functional).to be true
      end

      it "dysfunctions in infinity" do
        expect(feature.with_forecast(forecast_bulletin, layer).dysfunctions_in).to eq(1 / 0.0)
      end
    end
  end

  describe "#forecast_values_estimated_by", :features do
    let(:layer) { create :layer_with_features }
    let(:forecast_bulletin) { create :forecast_bulletin }
    let(:result_registering) { create :result_registering, forecast_bulletin: }
    let(:feature) { layer.features.first }
    let :forecast_value do
      create :forecast_value, forecast_bulletin_id: forecast_bulletin.id, feature:
    end

    before { forecast_value }

    it "returns the forecast value" do
      expect(feature.forecast_values_estimated_by(forecast_bulletin).all).to eq([forecast_value])
    end

    it "returns empty ActiveRecord if no forecast value" do
      forecast_value.destroy!

      expect(feature.forecast_values_estimated_by(forecast_bulletin).to_a).to eql([])
    end
  end
end
