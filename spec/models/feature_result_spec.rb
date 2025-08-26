# frozen_string_literal: true

# == Schema Information
#
# Table name: feature_results
#
#  id                                     :bigint           not null, primary key
#  details(Details of the feature result) :jsonb            not null
#  estimated_by_type                      :string           not null
#  evaluated_attribute                    :string
#  evaluated_by_type                      :string           not null
#  feature_type                           :string           not null
#  is_functional                          :boolean          not null
#  value_at                               :datetime         not null
#  created_at                             :datetime         not null
#  updated_at                             :datetime         not null
#  estimated_by_id                        :bigint           not null
#  evaluated_by_id                        :bigint           not null
#  feature_id                             :bigint           not null
#  feature_result_override_id             :bigint
#  result_registering_id                  :bigint
#
# Indexes
#
#  index_feature_results_on_estimated_by_type_and_estimated_by_id  (estimated_by_type,estimated_by_id)
#  index_feature_results_on_evaluated_by_type_and_evaluated_by_id  (evaluated_by_type,evaluated_by_id)
#  index_feature_results_on_feature_result_override_id             (feature_result_override_id)
#  index_feature_results_on_feature_type_and_feature_id            (feature_type,feature_id)
#  index_feature_results_on_result_registering_id                  (result_registering_id)
#  index_feature_results_search                                    (estimated_by_type,estimated_by_id,feature_type,evaluated_by_type,evaluated_by_id,id)
#
# Foreign Keys
#
#  fk_rails_...  (feature_result_override_id => feature_result_overrides.id)
#  fk_rails_...  (result_registering_id => result_registerings.id)
#
require "rails_helper"

RSpec.describe FeatureResult, type: :model do
  describe "#timespan" do
    let(:feature_result) { create :feature_result }

    context "when the feature is functional" do
      it "returns nil" do
        expect(feature_result.timespan).to be(nil)
      end
    end

    context "when the feature is dysfunctional" do
      it "returns the number of hours between the feature result's value_at and its forecast bulletin issued_at" do
        feature_result.is_functional = false
        feature_result.value_at = feature_result.estimated_by.issued_at + 1.hour
        expect(feature_result.timespan).to be(1)
      end
    end
  end

  describe "callbacks" do
    describe "after_update" do
      describe "#create_override_event" do
        let(:feature_result) { create :feature_result, is_functional: false }
        let :feature_result_override do
          build :feature_result_override, is_functional: true, feature_result: nil
        end

        context "when the feature result is overriden" do
          it "creates an event" do
            expect { feature_result.update override: feature_result_override }
              .to change(Event::FeatureResultOverride, :count).by(1)
          end

          it "creates an event with the correct details" do
            feature_result.update override: feature_result_override

            event = Event.last
            expect(event.details.symbolize_keys).to eql(
              feature_name: feature_result.feature.identifier,
              feature_id: feature_result.feature.id,
              feature_type_name: feature_result.feature.layer.name,
              is_functional: feature_result_override.is_functional,
              was_functional: feature_result.is_functional,
              old_status_timespan: feature_result.timespan,
              new_status_timespan: feature_result_override.timespan
            )
          end

          context "when the feature result override is created" do
            it "creates an event with the correct action" do
              feature_result.update override: feature_result_override
              event = Event.last
              expect(event.action).to eql("overridden")
            end
          end
        end

        context "when the overridden feature result is unoverridden" do
          let(:user) { create :user }

          before do
            feature_result.update override: feature_result_override
            feature_result_override.reload
          end

          it "creates an event" do
            expect do
              feature_result.unoverride! unoverridden_by: user
            end
              .to change(Event::FeatureResultOverride, :count).by(1)
          end

          it "creates an event with the correct details" do
            feature_result.unoverride! unoverridden_by: user

            event = Event.last
            expect(event.details.symbolize_keys).to eql(
              feature_name: feature_result.feature.identifier,
              feature_id: feature_result.feature.id,
              feature_type_name: feature_result.feature.layer.name,
              is_functional: feature_result.is_functional,
              was_functional: feature_result_override.is_functional,
              old_status_timespan: feature_result_override.timespan,
              new_status_timespan: feature_result.timespan
            )
          end

          context "when the feature result override is created" do
            it "creates an event with the correct action" do
              feature_result.unoverride! unoverridden_by: user
              event = Event.last
              expect(event.action).to eql("unoverridden")
            end
          end
        end
      end
    end
  end
end
