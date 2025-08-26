# frozen_string_literal: true

@feature_class.attribute_details.each { |attr| json.set! attr[:attribute_name], attr[:attribute_type] }
# json.url feature_url(feature, format: :json)
