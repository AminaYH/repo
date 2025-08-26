# frozen_string_literal: true

class AddOrganisationToForecastableModelsAndEvents < ActiveRecord::Migration[7.1]
  def change
    add_reference :forecastable_models, :organisation, foreign_key: true
    add_reference :events, :organisation, foreign_key: true
  end
end
