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
