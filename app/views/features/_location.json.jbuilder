# frozen_string_literal: true

json.location do
  json.id obj.location_id
  json.type obj.location_type
  json.label obj.location ? obj.location.label : ""
  json.layer_id obj.location ? obj.location.layer_id : ""
  coords = obj.location&.center&.split(" ") || []
  json.lat coords[1]
  json.lng coords[0]
end
