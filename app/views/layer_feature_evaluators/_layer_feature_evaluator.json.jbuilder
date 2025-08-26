# frozen_string_literal: true

json.extract! layer_feature_evaluator,
              :id,
              :uuid,
              :type,
              :config,
              :created_at,
              :updated_at,
              :config_schema,
              :feature_variable_id,
              :forecastable_model_id
json.has_feature_variable layer_feature_evaluator.class.has_feature_variable
