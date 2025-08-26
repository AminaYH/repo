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

RSpec.describe LayerFeatureEvaluator::Legacy, type: :model do
  let(:evaluator) { create :layer_feature_evaluator_legacy, type: "LayerFeatureEvaluator::Legacy" }
  let(:forecast_bulletin) { create :forecast_bulletin }
  let(:result_registering) { create :result_registering }

  describe "#evaluate_features!" do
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

    it "invalidates the layer cache" do
      allow(result_registering.forecast_bulletin).to receive(:invalidate_layer_cache!)
      evaluator.evaluate_features! result_registering
      expect(result_registering.forecast_bulletin).to have_received(:invalidate_layer_cache!)
    end
  end
end
