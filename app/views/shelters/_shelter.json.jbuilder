# frozen_string_literal: true

json.extract! shelter,
              :id,
              :organisation_id,
              :comment,
              :hazard_limitation,
              :season_from_doy,
              :season_to_doy,
              :accommodation_capacity,
              :accommodation_filling,
              :meal_capacity,
              :meal_filling,
              :food_reserve,
              :water_reserve,
              :hazard_limitation,
              :facilities,
              :services,
              :time_efficient,
              :created_at,
              :updated_at
json.partial! "features/location", obj: shelter
