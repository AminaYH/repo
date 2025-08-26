# frozen_string_literal: true

json.extract! feature_public_display,
              :id,
              :attribute_name,
              :position,
              :include_path,
              :column_name,
              :layer_type,
              :public_name,
              :feature_type,
              :null_value,
              :searchable,
              :created_at,
              :updated_at
json.url feature_public_display_url(feature_public_display, format: :json)
