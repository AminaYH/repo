# frozen_string_literal: true

class ImportedLayerValidator < ActiveModel::EachValidator
  def validate_each record, attribute, value
    record.errors[attribute] << (options[:message] || "is not a layer with data") unless value && value.is_imported?
  end
end
