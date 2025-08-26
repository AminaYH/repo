# frozen_string_literal: true
# == Schema Information
#
# Table name: forecast_bulletins
#
#  id                      :integer          not null, primary key
#  name                    :string
#  issued_at               :datetime         not null
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  forecast_alternative_id :integer
#  forecast_layer          :string
#  layers                  :jsonb
#
# Indexes
#
#  index_forecast_bulletins_on_forecast_alternative_id  (forecast_alternative_id)
#

require "rails_helper"

RSpec.describe ForecastBulletin, type: :model do
  describe "callbacks" do
    describe ".after_create" do
      let(:forecast_bulletin) { build :forecast_bulletin, id: 3 }

      it "creates an event" do
        expect(Event::ForecastBulletin).to receive(:create!).with(
          created_by: nil,
          eventable: forecast_bulletin,
          action: "created",
          details: {
            name: forecast_bulletin.name,
            forecastable_model: forecast_bulletin.forecastable_model.name
          },
          forecast_bulletin_id: forecast_bulletin.id,
          organisation: forecast_bulletin.forecastable_model.organisation
        )

        forecast_bulletin.save
      end

      context "when the forecast bulletin is created by a user" do
        let(:user) { create :user }
        let(:forecast_bulletin) { build :forecast_bulletin, created_by: user, id: 79 }

        it "creates an event" do
          expect(Event::ForecastBulletin).to receive(:create!).with(
            created_by: user,
            action: "created",
            eventable: forecast_bulletin,
            details: {
              name: forecast_bulletin.name,
              forecastable_model: forecast_bulletin.forecastable_model.name
            },
            forecast_bulletin_id: forecast_bulletin.id,
            organisation: forecast_bulletin.forecastable_model.organisation
          )
          forecast_bulletin.save
        end
      end
    end

    describe ".after_update" do
      context "when no significant changes" do
        let(:forecast_bulletin) { create :forecast_bulletin }

        it "does not create an event" do
          forecast_bulletin
          expect(Event::ForecastBulletin).not_to receive(:create!)
          forecast_bulletin.update updated_at: Time.current
        end
      end
    end
  end

  describe "#forecast_values_for", :features do
    let(:forecast_bulletin) { create :forecast_bulletin }
    let(:layer) { create :layer_with_features }
    let(:layer_feature) { layer.features.first }
    let :forecast_values do
      forecast_bulletin.forecast_alternative.time_intervals.map do |time_interval|
        create :forecast_value,
               forecast_bulletin_id: forecast_bulletin.id,
               feature: layer_feature,
               occurs_at: forecast_bulletin.issued_at + time_interval.from.hours,
               time_interval: time_interval.from
      end
    end

    before { forecast_values }

    it "returns the forecast values for the given layer" do
      expect(layer_feature).to be_a(FeatureClass)
      expect(forecast_bulletin.forecast_values_for(layer_feature)).to eql(forecast_values)
    end
  end

  describe "#find_or_initialize_forecast_value_at_time_interval", :features do
    let(:forecast_bulletin) { create :forecast_bulletin }
    let(:layer) { create :layer_with_features }
    let(:layer_feature) { layer.features.first }
    let(:time_interval) { forecast_bulletin.forecast_alternative.time_intervals.first }

    it "returns a new forecast value if none exists" do
      expect(
        forecast_bulletin.find_or_initialize_forecast_value_at_time_interval(
          layer_feature,
          time_interval
        )
      ).to be_new_record
    end

    it "returns an existing forecast value if one exists" do
      forecast_value = create :forecast_value,
                              forecast_bulletin:,
                              feature: layer_feature,
                              occurs_at: forecast_bulletin.issued_at + time_interval.from.hours,
                              time_interval: time_interval.from

      expect(
        forecast_bulletin.find_or_initialize_forecast_value_at_time_interval(
          layer_feature,
          time_interval
        )
      ).to eql(forecast_value)
    end
  end
end
