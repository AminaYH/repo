# frozen_string_literal: true

json.extract! event,
              :id,
              :action,
              :eventable_type,
              :eventable_id,
              :occured_at,
              :type,
              :created_by_id,
              :created_at,
              :updated_at,
              :icon,
              :icon_color
json.title event.class::TITLE
json.url event_url(event, format: :json)
if event.eventable
  json.eventable do
    json.extract! event.eventable, *event.eventable.attributes.keys
    json.url url_for(event.eventable)
  end
  json.eventable_url url_for(event.eventable)
end
json.created_by do
  case event.created_by_type
    when "User"
      json.extract! event.created_by, :id, :username, :name, :email
      json.url user_url(event.created_by, format: :json)
    when nil
      json.name "System"
    else
      json.extract! event.created_by, :id, :name
      json.url service_url(event.created_by, format: :json)
  end
end

if event.eventable_type == "FeatureResult" && event.eventable
  json.feature event.eventable.feature.to_custom_geojson(event.eventable.estimated_by)
end

json.details do
  json.extract! event.details, *event.details.keys
  if event.details["result_registering"]
    json.result_registering do
      json.extract! event.details["result_registering"], *event.details["result_registering"].keys
      json.json_url result_registering_url(event.details["result_registering"]["id"], format: :json)
      json.url result_registering_url(event.details["result_registering"]["id"])
      if event.details["result_registering"]["started_at"] && event.details["result_registering"]["elapsed_time"]
        json.elapsed_time distance_of_time_in_words(
          event.details["result_registering"]["started_at"],
          Time.zone.local(event.details["result_registering"]["started_at"]) + event.details["result_registering"]["elapsed_time"],
          include_seconds: true
        )
      end
    end
  end
end
