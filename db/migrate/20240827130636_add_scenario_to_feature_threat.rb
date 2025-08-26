# frozen_string_literal: true

class AddScenarioToFeatureThreat < ActiveRecord::Migration[7.1]
  def change
    add_reference :feature_threats, :scenario, foreign_key: {to_table: :layers}
  end
end
