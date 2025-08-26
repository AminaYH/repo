# frozen_string_literal: true

# == Schema Information
#
# Table name: events
#
#  id                                                                  :bigint           not null, primary key
#  action(The action that the event is about)                          :string           not null
#  created_by_type                                                     :string
#  details(The details of the event)                                   :jsonb            not null
#  eventable_type                                                      :string           not null
#  occured_at(The date and time when the event occured)                :datetime         not null
#  type(The type of the event)                                         :string           not null
#  created_at                                                          :datetime         not null
#  updated_at                                                          :datetime         not null
#  created_by_id(The user or service who created the event)            :bigint
#  eventable_id(The object that the event is about)                    :bigint           not null
#  forecast_bulletin_id(The forecast bulletin that the event is about) :bigint
#  organisation_id                                                     :bigint
#
# Indexes
#
#  index_events_on_created_by_type_and_created_by_id  (created_by_type,created_by_id)
#  index_events_on_eventable_type_and_eventable_id    (eventable_type,eventable_id)
#  index_events_on_forecast_bulletin_id               (forecast_bulletin_id)
#  index_events_on_occured_at                         (occured_at)
#  index_events_on_organisation_id                    (organisation_id)
#  index_events_on_type                               (type)
#
# Foreign Keys
#
#  fk_rails_...  (forecast_bulletin_id => forecast_bulletins.id)
#  fk_rails_...  (organisation_id => organisations.id)
#
require "rails_helper"

RSpec.describe Event, type: :model do
  context "without a type" do
    let(:base_event) { build :event, type: nil }

    it "is not valid" do
      expect(base_event).not_to be_valid
    end
  end

  describe "with a type" do
    describe "scopes" do
      let(:event) { create :event }

      describe ".of_types" do
        it "returns the event" do
          expect(Event::ForecastBulletin.of_types(event.type)).to include(event)
        end
      end

      describe ".created_by" do
        it "returns the event" do
          expect(Event::ForecastBulletin.created_by(event.created_by)).to include(event)
        end
      end

      describe ".having_occured_at" do
        it "returns the event" do
          expect(Event::ForecastBulletin.having_occured_at(event.occured_at)).to include(event)
        end
      end

      describe ".having_details" do
        it "returns the event" do
          expect(Event::ForecastBulletin.having_details(event.details)).to include(event)
        end
      end

      describe ".between" do
        it "returns the event" do
          expect(
            Event::ForecastBulletin.between(
              event.occured_at - 1.day,
              event.occured_at + 1.day
            )
          ).to include(event)
        end
      end
    end

    describe "validations" do
      let(:base_event) { build :event }

      it "is valid" do
        expect(base_event).to be_valid
      end
    end
  end
end
