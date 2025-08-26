# frozen_string_literal: true

json.extract! feature_variable, :id, :name, :variable_type, :layer_id, :created_at, :updated_at, :requirement_ids
json.layer_name feature_variable.layer.name
json.layer_feature_evaluator_type feature_variable.layer_feature_evaluator.try(:type)
json.layer_feature_evaluator feature_variable.layer_feature_evaluator.try(:attributes)
unless feature_variable.new_record?
  json.url layer_variable_url(feature_variable.layer, feature_variable, format: :json)
end
