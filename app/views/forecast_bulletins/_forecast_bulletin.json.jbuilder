# frozen_string_literal: true

json.key_format! camelize: :lower
json.extract! forecast_bulletin,
              :id,
              :name,
              :issued_at,
              :created_at,
              :updated_at,
              :forecast_alternative,
              # :forecastable_features,
              :layer_feature_evaluators,
              :active_result_registerings,
              :layers

intervals = (0..(forecast_bulletin.forecastable_model.time_intervals.count - 1)).step(12).to_a
json.layer forecast_bulletin.forecast_layer_path 0
if request.present?
  if forecast_bulletin.layers.is_a? String
    json.tiles ["#{request.protocol}#{request.host_with_port}/p/maps/#{forecast_bulletin.tegola_map}/{z}/{x}/{y}.pbf?md5=#{secure_link_md5 "maps", forecast_bulletin.tegola_map, request.remote_ip}"] # rubocop:disable Layout/LineLength
    json.url "#{request.protocol}#{request.host_with_port}/p/capabilities/#{forecast_bulletin.tegola_map}?md5=#{secure_link_md5 "capabilities", forecast_bulletin.tegola_map, request.remote_ip}" # rubocop:disable Layout/LineLength
    json.layer_name forecast_bulletin.forecast_layer_name
  elsif forecast_bulletin.layers.is_a? Hash
    json.tiles(intervals.map { |int| ["#{request.protocol}#{request.host_with_port}/p/maps/#{forecast_bulletin.tegola_map int}/{z}/{x}/{y}.pbf?md5=#{secure_link_md5 "maps", forecast_bulletin.tegola_map(int), request.remote_ip}"] }) # rubocop:disable Layout/LineLength
    json.url(intervals.map { |int| "#{request.protocol}#{request.host_with_port}/p/capabilities/#{forecast_bulletin.tegola_map int}?md5=#{secure_link_md5 "capabilities", forecast_bulletin.tegola_map(int), request.remote_ip}" }) # rubocop:disable Layout/LineLength
    json.layer_name(intervals.map { |int| forecast_bulletin.forecast_layer_name int })
  end
end
json.forecast_values do |json|
  json.array! forecast_bulletin.forecast_values.where(time_interval: 0) do |forecast_value|
    json.partial! "forecast_values/forecast_value", forecast_value:
  end
end

json.forecastable_model do |json|
  json.partial! "forecastable_models/forecastable_model", forecastable_model: forecast_bulletin.forecastable_model
end
json.evaluationsCompleted forecast_bulletin.evaluations_complete?
json.evaluationsCompletedAt forecast_bulletin.evaluations_completed_at
json.missingEvaluations forecast_bulletin.missing_evaluations
# if forecast_bulletin.persisted?
#   json.url Rails.application.routes.url_helpers.forecast_bulletin_url(forecast_bulletin, format: :json)
# end
