# frozen_string_literal: true

json.array! @layers do |l|
  json.extract! l, :id, :name
end
