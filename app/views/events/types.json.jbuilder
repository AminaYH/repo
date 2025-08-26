# frozen_string_literal: true

json.array! Event.descendants do |event|
  json.name event::TITLE
  json.type event.name
  json.icon event::EVENT_ICON
  json.color event::EVENT_COLOR
end
