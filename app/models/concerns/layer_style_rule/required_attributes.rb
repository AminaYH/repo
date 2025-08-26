# frozen_string_literal: true

class LayerStyleRule
  module RequiredAttributes
    extend ActiveSupport::Concern

    # Returns the SQL query attributes used by this style's rules
    # @return [Array<String>] the SQL query attributes
    # @example
    # ["CAST(name AS varchar) AS name", "CAST(age AS number) AS age"]
    def sql_query_attributes
      query_attributes = filter_sql_query_attributes + style_sql_query_attributes

      query_attributes << sql_timefield_select if time_field.present?
      query_attributes.flatten.compact
    end

    # Returns the SQL select for the given filter
    # @return [Array<String>] the SQL select
    # @example
    # ["CAST(name AS varchar) AS name", "CAST(age AS number) AS age"]
    def filter_sql_query_attributes
      return [] if filters.blank?

      filters.map { |filter| sql_select filter }
    end

    # Returns the SQL select for the given time field
    # @return [String] the SQL select
    def sql_timefield_select
      %(CAST(#{time_field["sql"]} AS INTEGER) AS #{time_field["propertyName"].downcase})
    end

    # Returns an Array of the attributes used by this style's rules, with their type
    # @return [Array<Hash>] the attributes with their type
    # @example
    #  [{name: 'name', type: 'varchar'}, {name: 'age', type: 'number'}]
    # @note The type is used to generate the SQL query
    # @see #sql_query_attributes
    # @see #sql_column_type
    def used_attributes_with_type
      attrs = time_field_attributes_with_type
      attrs += filters_attributes_with_type
      attrs += style_attributes_with_type
      attrs.compact.uniq { |attr| attr[:name] }
    end

    # Returns an Array of the attributes used by this style's filters, with their type
    # @return [Array<Hash>] the attributes with their type
    # @example
    # [{name: 'name', type: 'varchar'}, {name: 'age', type: 'number'}]
    def filters_attributes_with_type
      return [] if filters.blank?

      filters.map { |filter| {name: filter["propertyName"], type: sql_column_type(filter["propertyValue"])} }
    end

    # Returns an Array of the attributes used by this style's rules, with their type
    # @return [Array<Hash>] the attributes with their type
    # @example
    # [{name: 'name', type: 'varchar'}, {name: 'age', type: 'number'}]
    def style_attributes_with_type
      return [] if style.blank?

      attr_types = []
      style.map do |_attribute_name, attribute_value|
        placeholders = attribute_value.to_s.scan(/(?:%([^%]+)%([^%]*))/)
        next if placeholders.empty?

        attr_types += placeholders.map { |placeholder| {name: placeholder.first, type: "varchar"} }
      end
      attr_types.uniq
    end

    # Returns an Array of the attributes used by this style's rules, with their type
    # @return [Array<Hash>] the attributes with their type
    # @example
    # [{name: 'name', type: 'varchar'}, {name: 'age', type: 'number'}]
    def time_field_attributes_with_type
      return [] if time_field.blank?

      [{name: time_field["propertyName"], type: "number"}]
    end

    # Returns an Array of the attributes used by this style's rules
    # @return [Array<String>] the attributes
    # @example
    # ['name', 'age']
    def style_sql_query_attributes
      attr_types = []
      style&.map do |_attribute_name, attribute_value|
        placeholders = attribute_value.to_s.scan(/(?:%([^%]+)%([^%]*))/)
        next if placeholders.empty?

        attr_types += placeholders.map { |placeholder| placeholder_to_sql placeholder }
      end
      attr_types.uniq
    end

    # Returns the SQL select for the given filter
    # @param [Hash] filter
    # @return [String] the SQL select
    def sql_select filter
      if %w[propertyName propertyValue].any? { |key| filter[key].nil? }
        fail FilterAttributeNotFound, "Filter attribute not found in #{filter.inspect}"
      end

      sql_type = sql_column_type filter["propertyValue"]
      attribute_alias = filter["propertyName"].downcase
      %(CAST(#{filter["sql"]} AS #{sql_type}) AS #{attribute_alias})
    end

    # Returns the thype of the given property value (varchar, number, boolean)
    # @param [String] property_name
    # @return [String] the type
    # @example
    # sql_column_type "name"
    # # => "varchar"
    # sql_column_type 42
    # # => "number"
    # sql_column_type true
    # # => "boolean"
    def sql_column_type property_value
      case property_value.class.to_s
        when "FalseClass", "TrueClass" then "boolean"
        when "Numeric", "Integer", "Float" then "number"
        else "varchar"
      end
    end

    # Returns the SQL select for the given placeholder
    # @param [Array<String>] placeholder
    # @return [String] the SQL select
    # @example
    # placeholder_to_sql ["%name%", " ", "%age%"]
    # # => "CAST(CONCAT(name, ' ', age) AS varchar) AS name_age"
    def placeholder_to_sql placeholder
      first_arg = placeholder.first
      next_args = placeholder[1..].map { |pl| "'#{pl}'" }
                                  .join(", ")
      filter = {
        "sql" => "CONCAT(#{first_arg}, #{next_args})",
        "propertyName" => first_arg,
        "propertyValue" => "CONCAT(#{first_arg}, #{next_args})"
      }
      sql_select filter
    end

    class FilterAttributeNotFound < StandardError; end
  end
end
