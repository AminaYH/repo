# frozen_string_literal: true

# == Schema Information
#
# Table name: forecastable_models
#
#  id                :bigint           not null, primary key
#  attribute_name    :string           not null
#  display_intervals :jsonb
#  forecasted_type   :string
#  functional_type   :string           default("map_day")
#  interval_type     :string           default("hours"), not null
#  layer_paint       :jsonb
#  name              :string           not null
#  time_intervals    :jsonb            not null, is an Array
#  type              :string           default("ForecastableModel::UserDefined"), not null
#  unit              :string
#  variable_name     :string           default("Hauteur d'eau")
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  organisation_id   :bigint
#
# Indexes
#
#  index_forecastable_models_on_organisation_id  (organisation_id)
#
# Foreign Keys
#
#  fk_rails_...  (organisation_id => organisations.id)
#
FactoryBot.define do
  factory :forecastable_model, class: "ForecastableModel::UserDefined" do
    transient { interval_count { 2 } }

    sequence(:attribute_name) { |n| "forecast_attribute_#{n}" }
    organisation
    forecasted_type { "UserDefinedModel" }
    forecastable_model_entries { [] }
    sequence(:name) { |n| "Couche_#{n}" }
    type { "ForecastableModel::UserDefined" }
    time_intervals do
      intervals = []
      interval_count.times { |n| intervals << TimeInterval.new(from: n * 24, to: (n + 1) * 24) }
      intervals
    end
  end

  factory :forecastable_layer, class: "ForecastableModel::Layer" do
    sequence(:attribute_name) { |n| "forecast_attribute_#{n}" }
    organisation
    forecasted_type { create(:layer).class.name }
    forecastable_model_entries { [] }
    name { "#{Faker::Creature::Animal.name} Forecast" }
    type { "ForecastableModel::Layer" }
    time_intervals { [TimeInterval.new(from: 0, to: 24), TimeInterval.new(from: 24, to: 48)] }
  end
end
