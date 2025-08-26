# frozen_string_literal: true

json.extract! layer, :id, :name, :paint
json.icon "/layers/#{layer.id}/icon.svg"
json.geometry_type layer.geometry_type
