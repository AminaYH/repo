# frozen_string_literal: true

class AddConfigToLayerFeatureEvaluators < ActiveRecord::Migration[6.0]
  def change
    add_column :layer_feature_evaluators, :config, :jsonb
  end
end
