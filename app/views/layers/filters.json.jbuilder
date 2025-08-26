# frozen_string_literal: true

json.forecast_bulletin @forecast_bulletin

layer_values_groups = @layer.value_groups

json.value_groups do
  json.array! layer_values_groups do |value_group|
    source = @layer.group_option_feature_for value_group
    json.name value_group
    json.options @forecast_bulletin.forecastable_model.filter_options_for(source)
    json.forecasts do
      json.array! @forecast_bulletin.forecastable_model.time_intervals do |time_interval|
        forecast = @forecast_bulletin.forecast_values.where(time_interval: time_interval.from, feature: source).first
        json.interval time_interval.from
        json.value forecast&.value
        json.human_readable_value forecast&.human_readable_value
      end
    end
  end
end
