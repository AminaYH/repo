# frozen_string_literal: true

# == Schema Information
#
# Table name: layer_feature_evaluators
#
#  id                    :integer          not null, primary key
#  type                  :string           not null
#  feature_variable_id   :integer
#  uuid                  :uuid             not null
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  config                :jsonb
#  forecastable_model_id :integer
#
# Indexes
#
#  index_layer_feature_evaluators_on_feature_variable_id    (feature_variable_id)
#  index_layer_feature_evaluators_on_forecastable_model_id  (forecastable_model_id)
#

require "rails_helper"

RSpec.describe LayerFeatureEvaluator::SwimwaterOpenings, type: :model do
  let(:forecast_bulletin) { create :forecast_bulletin }
  let(:forecast_alternative) { forecast_bulletin.forecast_alternative }
  let(:forecastable_model) { forecast_bulletin.forecastable_model }
  let :evaluator do
    create :layer_feature_evaluator_swimwater_openings, forecastable_model:
  end
  let(:result_registering) { create :result_registering, forecast_bulletin:, layer_feature_evaluator: evaluator }
  let(:layer) { evaluator.feature_variable.layer }

  let :next_forecast_bulletin do
    create :forecast_bulletin, forecast_alternative:, issued_at: forecast_bulletin.issued_at + 1.day
  end
  let :next_result_registering do
    create :result_registering, forecast_bulletin: next_forecast_bulletin, layer_feature_evaluator: evaluator
  end

  describe "#evaluate_features!", :features do
    context "when parameter is not a ResultRegistering" do
      it "raises an error" do
        expect { evaluator.evaluate_features!(Layer.new) }
          .to raise_error(ArgumentError)
      end
    end

    context "when parameter is a ResultRegistering" do
      it "does not raise an error" do
        expect { evaluator.evaluate_features!(result_registering) }
          .not_to raise_error
      end
    end

    it "create results if none" do
      expect(forecast_bulletin.forecastable_model.last_results.count).to eq(0)
      evaluator.evaluate_features! result_registering
      result_registering.update completed_at: DateTime.now
      expect(forecast_bulletin.forecastable_model.last_results.count).to eq(layer.features.count * evaluator.config["horizons"].size)
    end

    context "shift results if already exists" do
      it "Update tomorrow opening" do
        evaluator.evaluate_features! result_registering
        result_registering.update completed_at: DateTime.now

        forecast_bulletin.forecastable_model.last_results.second_to_last.update is_functional: false,
                                                                                details: {my_check: false}

        evaluator.evaluate_features! next_result_registering
        next_result_registering.update completed_at: DateTime.now
        expect(next_forecast_bulletin.forecastable_model.last_results.first.is_functional).to be(false)
        expect(next_forecast_bulletin.forecastable_model.last_results.first.details["my_check"]).to be(false)
        expect(next_forecast_bulletin.forecastable_model.last_results.second.is_functional).to be(false)
        expect(next_forecast_bulletin.forecastable_model.last_results.second.details["my_check"]).to be(false)
        expect(next_forecast_bulletin.forecastable_model.last_results.second_to_last.is_functional).to be(true)
        expect(next_forecast_bulletin.forecastable_model.last_results.last.is_functional).to be(true)
      end
    end
  end
end
