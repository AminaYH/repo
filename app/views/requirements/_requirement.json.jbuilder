# frozen_string_literal: true

json.extract! requirement,
              :id,
              :feature_attribute,
              :feature_result,
              :comparator,
              :dependency_variable_id,
              # :dependency_variable,
              :feature_dependency_config_id,
              :created_at,
              :updated_at
# :layer_id
# Par exemple, là j'ai du customiser un peu l'attribut url
unless requirement.new_record? || @feature_dependency_config.blank?
  json.url layer_feature_dependency_config_requirement_url(
    @layer,
    @feature_dependency_config,
    requirement,
    format: :json
  )
end
