# frozen_string_literal: true

class DeleteOldTable < ActiveRecord::Migration[6.0]
  def change
    %i[
      sensor_forecasts
      feature_dependency_mappings
      feature_value_dependency_mappings
      layer_scenarios
      forecastable_entities
    ].each do |table|
      drop_table table, if_exists: true, force: :cascade
    end
  end
end
