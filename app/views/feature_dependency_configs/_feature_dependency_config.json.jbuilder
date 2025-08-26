# frozen_string_literal: true

json.extract! feature_dependency_config,
              :id,
              :layer_id,
              :dependency_id,
              :created_at,
              :updated_at,
              :feature_attribute,
              :dependency_attribute,
              :requirements
# json.layer feature_dependency_config.layer
# json.dependency feature_dependency_config.dependency

unless feature_dependency_config.new_record? || @layer.blank?
  json.url layer_feature_dependency_config_url(@layer, feature_dependency_config, format: :json)
end
