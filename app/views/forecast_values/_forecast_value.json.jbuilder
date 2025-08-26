# frozen_string_literal: true

json.extract! forecast_value,
              :id,
              :value,
              :occurs_at,
              :feature_type,
              :feature_id,
              :attribute_name,
              :forecast_bulletin_id,
              :time_interval,
              :created_at,
              :updated_at,
              :human_readable_value,
              :feature_name
