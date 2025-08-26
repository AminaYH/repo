# frozen_string_literal: true

class AddForecastableModelReferenceToLayerFeatureEvaluators < ActiveRecord::Migration[6.0]
  def change
    add_reference :layer_feature_evaluators, :forecastable_model, foreign_key: true
  end
end
