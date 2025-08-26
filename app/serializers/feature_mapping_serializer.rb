# frozen_string_literal: true

module FeatureMappingSerializer
  module_function

  def dump array
    fail StandardError, "Expected Array, got #{array.class}" unless array.is_a? Array

    array
  end

  def load array
    return array if array.nil?
    fail StandardError, "Expected Array, got #{array.class}" unless array.is_a? Array

    (array || []).map { |hash| FeatureMapping.new hash }
  end
end
