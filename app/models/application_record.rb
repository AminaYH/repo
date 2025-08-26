# frozen_string_literal: true

# Base model class
class ApplicationRecord < ActiveRecord::Base
  self.abstract_class = true

  def self.attribute_js_types only = []
    return {} unless table_exists?

    only = only.flatten.map(&:to_s)
    attr_def = {}

    columns.each do |c|
      next if only.present? && !only.include?(c.name)

      attr_def[c.name] = to_js_type c.type
    end
    attr_def
  end

  def self.to_js_type type
    case type
      when :boolean then "boolean"
      when :decimal, :integer, :float then "number"
      else "string"
    end
  end
end
