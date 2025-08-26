# frozen_string_literal: true

# Recursively transform all keys in a hash from camelCase to snake_case
# @see https://stackoverflow.com/a/58130602/281573
# TODO: Remove with Rails 6.1
module DeepTransformKeys
  def deep_transform_keys!(&)
    @parameters.deep_transform_keys!(&)
    self
  end
end

ActionController::Parameters.include DeepTransformKeys
