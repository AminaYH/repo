# frozen_string_literal: true

json.array! @forecast_bulletins, partial: "forecast_bulletins/minimal_forecast_bulletin", as: :forecast_bulletin
