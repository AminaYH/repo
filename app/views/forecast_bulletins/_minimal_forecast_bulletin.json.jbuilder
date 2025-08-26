# frozen_string_literal: true

json.extract! forecast_bulletin, :id, :name, :issued_at
json.forecasts forecast_bulletin.forecast_values.map do |forecast_value|
  json.extract! forecast_value, :id, :attribute_name, :value, :occurs_at
  json.feature do
    forecast_value.feature.attributes.each do |key, value|
      next if %w[id created_at updated_at forecastable_model_id].include? key

      json.set! key, value
    end
  end
end
json.name forecast_bulletin.forecastable_model.name
json.alternative_name forecast_bulletin.forecast_alternative.name
json.forecast_values forecast_bulletin.forecast_values
json.url forecast_bulletin_url(forecast_bulletin, format: :json) if forecast_bulletin.persisted?
