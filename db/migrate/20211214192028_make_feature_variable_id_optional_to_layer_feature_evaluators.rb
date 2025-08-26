# frozen_string_literal: true

class MakeFeatureVariableIdOptionalToLayerFeatureEvaluators < ActiveRecord::Migration[6.0]
  def change
    change_column_null :layer_feature_evaluators, :feature_variable_id, true
  end
end
