# frozen_string_literal: true

json.extract! result_registering,
              :id,
              :forecast_bulletin_id,
              :created_at,
              :started_at,
              :completed_at,
              :elapsed_time,
              :status
json.url forecastable_model_layer_feature_evaluator_result_registering_url(
  @forecastable_model.becomes(ForecastableModel),
  @result_registering.layer_feature_evaluator,
  @result_registering,
  format: :json
)
