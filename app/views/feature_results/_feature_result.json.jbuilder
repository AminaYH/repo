# frozen_string_literal: true

json.extract! feature_result, :id, :feature_id, :is_functional, :value_at, :estimated_by_id, :created_at, :updated_at
json.url feature_result_url(feature_result, format: :json)
