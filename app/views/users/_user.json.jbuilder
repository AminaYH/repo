# frozen_string_literal: true

json.extract! user, :id, :created_at, :updated_at, :authorized_features, :username, :email, :default_map_id
json.roles user.visible_roles
json.maps user.maps
json.url user_url(user, format: :json)
