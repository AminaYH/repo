# frozen_string_literal: true

require "rails_helper"

RSpec.describe "events/index" do
  let(:current_user) { create :user }

  before do
    @organisation = assign :organisation, build(:organisation)
    eventable = create :feature_result_override
    Event.delete_all
    Event::FeatureResultOverride.create! action: "overridden", created_by: nil, eventable:, organisation: @organisation
    Event::FeatureResultOverride.create! action: "overridden", created_by: nil, eventable:, organisation: @organisation
    q = Event.ransack
    assign :q, q
    assign :events, q.result.all.page(0)
    allow(view).to receive(:current_user).and_return(current_user)
  end

  it "renders a list of events" do
    render
    assert_select "tr>td", text: t("overridden"), count: 2
    assert_select "tr>td", text: t("Event::FeatureResultOverride"), count: 2
  end
end
