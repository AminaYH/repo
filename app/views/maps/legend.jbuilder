# frozen_string_literal: true

json.array! @layers do |l|
  json.extract! l, :id, :name
  json.height l.name.split("_")[1].to_f / 1000
  json.risk l.name.split("_")[1]
  json.layer "#{l.tegola_map}/#{l.name.downcase}"
  json.tiles ["#{request.protocol}#{request.host_with_port}/p/maps/#{l.tegola_map}/{z}/{x}/{y}.pbf?md5=#{secure_link_md5("maps", l.tegola_map, request.remote_ip)}"] # rubocop:disable Style/MethodCallWithArgsParentheses,Layout/LineLength
  json.url "#{request.protocol}#{request.host_with_port}/p/capabilities/#{l.tegola_map}?md5=#{secure_link_md5("capabilities", l.tegola_map, request.remote_ip)}" # rubocop:disable Layout/LineLength,Style/MethodCallWithArgsParentheses
end
