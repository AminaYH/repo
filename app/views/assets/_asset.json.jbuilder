# frozen_string_literal: true

json.extract! asset,
              :id,
              :organisation_id,
              :asset_type,
              :identifier,
              :hazard_limitation,
              :comment,
              :created_at,
              :updated_at
json.time_efficient time_spent_in_words(asset.time_efficient)
json.partial! "features/location", obj: asset
