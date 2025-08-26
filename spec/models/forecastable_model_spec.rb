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
require "rails_helper"

RSpec.describe ForecastableModel, type: :model do
  describe ".uniq_periods" do
    context "when there is one forecastable model" do
      it "returns the forecastable model periods" do
        create :forecastable_model, {interval_count: 3}
        uniq_periods = described_class.uniq_periods
        expect(uniq_periods.count).to eq(4)
        [
          {from: 0, to: 24},
          {from: 24, to: 48},
          {from: 48, to: 72},
          {from: -1, to: -1}
        ].each_with_index do |expected_period, index|
          expect(uniq_periods[index]).to have_attributes(expected_period)
        end
      end
    end
  end

  context "when model is layer", :features do
    let(:layer) { create :layer }
    let :forecastable_layer do
      build :forecastable_layer,
            forecasted_type: layer.feature_class.to_s,
            attribute_name: "forecast_attribute",
            name: layer.name
    end

    it "is valid" do
      expect(forecastable_layer).to be_valid
    end

    it "has type ForecastableModel::Layer" do
      expect(forecastable_layer.type).to eq("ForecastableModel::Layer")
    end
  end

  describe "#last_issued_forecast_bulletins" do
    let(:forecastable_model) { create :forecastable_model }
    let :forecast_alternatives do
      create_list :forecast_alternative, 3, forecastable_model:
    end
    let :forecast_bulletins do
      forecast_alternatives.map { |forecast_alternative| create :forecast_bulletin, forecast_alternative: }
    end
    let(:last_issued_forecast_bulletins) { forecastable_model.last_issued_forecast_bulletins }

    before do
      issued_at = Time.zone.now
      forecast_bulletins.each { |forecast_bulletin| forecast_bulletin.update! issued_at: }

      older = create :forecast_bulletin, forecast_alternative: forecast_alternatives.first
      older.update! issued_at: issued_at - 1.day
    end

    it "returns last issued forecast bulletins" do
      expect(last_issued_forecast_bulletins).to eq(forecast_bulletins.sort_by(&:forecast_alternative_id).reverse)
    end
  end
end
