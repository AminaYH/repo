# frozen_string_literal: true

module Serializable
  extend ActiveSupport::Concern
  def initialize json
    return if json.blank?

    json = JSON.parse(json) if json.is_a? String
    # Will only set the properties that have an accessor,
    # such as those provided to an attr_accessor call.
    json.to_hash.each { |k, v| public_send :"#{k}=", v }
  end
  class_methods do
    def load json
      return if json.blank?

      new json
    end

    def dump obj
      # Make sure the type is right.
      return obj.to_json if obj.is_a? self

      fail StandardError, "Expected #{self}, got #{obj.class}"
    end
  end
end
