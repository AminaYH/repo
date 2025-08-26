# frozen_string_literal: true

json.extract! feature_result_override, :id, :is_functional, :details, :overridden_by_id, :created_at, :updated_at
json.url feature_result_override_url(feature_result_override, format: :json)
