# frozen_string_literal: true

json.array! @forecastable_models, partial: "forecastable_models/forecastable_model_list", as: :forecastable_model
