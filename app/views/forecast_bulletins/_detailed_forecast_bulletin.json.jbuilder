# frozen_string_literal: true

json.extract! forecast_bulletin,
              :id,
              :name,
              :issued_at,
              :created_at,
              :updated_at,
              :forecast_values,
              :forecastable_features
