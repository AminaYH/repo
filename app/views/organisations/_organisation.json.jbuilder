# frozen_string_literal: true

json.extract! organisation,
              :id,
              :name,
              :workspace,
              :license,
              :nb_users,
              :nb_admins,
              :expire_at,
              :created_at,
              :updated_at
json.url organisation_url(organisation, format: :json)
