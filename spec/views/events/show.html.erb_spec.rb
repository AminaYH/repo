# frozen_string_literal: true

require "rails_helper"

RSpec.describe "events/show" do
  before do
    @organisation = assign :organisation, build(:organisation)

    @event = assign(
      :event,
      Event::FeatureResultOverride.create!(
        eventable: create(:feature_result_override),
        action: "overridden",
        details: {},
        created_by: nil,
        organisation: @organisation
      )
    )
  end

  it "renders attributes in <p>" do
    render
  end
end
