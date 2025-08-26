# frozen_string_literal: true

json.extract! layer_source, :id, :name, :fields, :created_at, :updated_at
json.url layer_source_url(layer_source, format: :json)
