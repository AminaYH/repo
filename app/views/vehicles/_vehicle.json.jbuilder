# frozen_string_literal: true

json.extract! vehicle,
              :id,
              :organisation_id,
              :name,
              :fuel,
              :range,
              :hazard_limitation,
              :plate_number,
              :passengers,
              :license_required,
              :comment,
              :created_at,
              :updated_at

json.partial! "features/location", obj: vehicle
json.current_position do
  if vehicle.current_lat.present? && vehicle.current_lng.present?
    json.lat vehicle.current_lat
    json.lng vehicle.current_lng
  else
    json.null!
  end
end
