# frozen_string_literal: true

module TimeIntervalSerializer
  module_function

  def dump array
    fail StandardError, "Expected Array, got #{array.class}" unless array.is_a? Array

    array
  end

  def load array
    return array if array.nil?

    fail StandardError, "Expected Array, got #{array.class}" unless array.is_a? Array

    (array || []).map { |hash| TimeInterval.new hash }
  end
end
