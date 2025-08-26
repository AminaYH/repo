json.extract! scenario, :id, :name
json.height scenario.level
json.risk scenario.risk
if scenario.tegola_map
  json.layer "#{scenario.tegola_map}/#{scenario.feature_type.gsub "_features", ""}"
  json.tiles ["#{request.protocol}#{request.host_with_port}/p/maps/#{scenario.tegola_map}/{z}/{x}/{y}.pbf?md5=#{secure_link_md5("maps", scenario.tegola_map, request.remote_ip)}"] # rubocop:disable Style/MethodCallWithArgsParentheses,Layout/LineLength
  json.url "#{request.protocol}#{request.host_with_port}/p/capabilities/#{scenario.tegola_map}?md5=#{secure_link_md5("capabilities", scenario.tegola_map, request.remote_ip)}" # rubocop:disable Layout/LineLength,Style/MethodCallWithArgsParentheses
  json.layer_name scenario.feature_type.gsub "_features", ""
end
json.station scenario.groupped_in if scenario.groupped_in
json.station_id scenario.reference_id if scenario.reference
