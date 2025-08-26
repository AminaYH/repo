# frozen_string_literal: true

module ImportForecastService
  module_function

  def csv_forecast_single_station file_path, forecastable_model, station_id
    csv_lines = CSV.read file_path
    headers = csv_lines.shift
    alternatives = forecastable_model.forecast_alternatives

    issued_at = Time.zone.parse csv_lines[0][0]

    alternatives.map do |forecast_alternative|
      column = headers.index { |a| a == forecast_alternative.name }
      forecast_values = forecastable_model.time_intervals.each_with_index.filter_map do |interval, index|
        next if index >= csv_lines.length

        {
          time_interval: interval.from,
          feature_type: forecastable_model.forecasted_type,
          feature_id: station_id,
          value: csv_lines[index][column].to_f
        }
      end
      name = "Forecast ##{forecastable_model.forecast_bulletins.count + 1}"
      ForecastBulletin.create!(
        {
          forecast_alternative:,
          name:,
          issued_at:,
          forecast_values_attributes: forecast_values
        }
      )
    end
  end

  def csv_forecast_multi_stations file_path, forecast_alternative
    csv_lines = CSV.read file_path
    headers = csv_lines.shift
    forecastable_model = forecast_alternative.forecastable_model
    stations = forecastable_model.organisation.references.first.features
    stations_ids = headers.filter_map do |header|
      station = stations.find_by cdstationh: header
      next unless station

      [header, station.ogc_fid]
    end.to_h

    issued_at = Time.zone.parse csv_lines[0][0]

    forecast_values = forecastable_model.time_intervals.each_with_index.filter_map do |interval, index|
      next if index >= csv_lines.length

      headers.each_with_index.filter_map do |header, column|
        next unless stations_ids[header]

        {
          time_interval: interval.from,
          feature_type: forecastable_model.forecasted_type,
          feature_id: stations_ids[header],
          value: csv_lines[index][column].to_f
        }
      end
    end.flatten
    name = "Forecast ##{forecastable_model.forecast_bulletins.count + 1}"
    ForecastBulletin.create!(
      {
        forecast_alternative:,
        name:,
        issued_at:,
        forecast_values_attributes: forecast_values
      }
    )
  end
end
