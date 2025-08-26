# frozen_string_literal: true

json.extract! forecastable_model,
              :id,
              :forecasted_type,
              :attribute_name,
              :variable_name,
              :name,
              :created_at,
              :updated_at,
              :forecast_alternatives,
              :interval_type,
              :forecastable_model_entries,
              :requirement_ids,
              :layer_feature_evaluator_ids,
              :time_intervals,
              :layer_paint,
              :functional_type,
              :unit,
              :has_threats
json.latest_bulletin_id forecastable_model.last_completed.id if forecastable_model.last_completed
json.display_intervals forecastable_model.intervals_with_colors
# json.forecasted_type_layer_id forecastable_model.forecasted_type.constantize.layer.id if forecastable_model.forecasted_type
if forecastable_model.persisted?
  json.url Rails.application.routes.url_helpers.forecastable_model_url(forecastable_model, format: :json)
end
