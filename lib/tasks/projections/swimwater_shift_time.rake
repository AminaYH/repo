# frozen_string_literal: true

namespace :projections do
  desc "Create a new bulletin to shift swimwater openings to next day"
  task swimwater_shift_time: :environment do
    ForecastableModel.all.joins(:layer_feature_evaluators)
                     .where(layer_feature_evaluators:
                      {type: "LayerFeatureEvaluator::SwimwaterOpenings"}).find_each do |forecastable_model|
      # if param "async", perform later, otherwise, perform now
      now = DateTime.now
      bulletins = forecastable_model.forecast_alternatives.first.forecast_bulletins
      bulletins.create issued_at: now, name: (now + 1.day).strftime("%Y-%m-%d")
    end
  end
end
