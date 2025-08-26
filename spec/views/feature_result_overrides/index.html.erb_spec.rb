# frozen_string_literal: true

require "rails_helper"

RSpec.describe "feature_result_overrides/index" do
  before do
    assign(
      :feature_result_overrides,
      [
        FeatureResultOverride.create!(is_functional: false, details: "", overridden_by: create(:user)),
        FeatureResultOverride.create!(is_functional: false, details: "", overridden_by: create(:user))
      ]
    )
  end

  it "renders a list of feature_result_overrides" do
    render
    assert_select "tr>td", text: false.to_s, count: 2
    # assert_select 'tr>td', text: ''.to_s, count: 2
    # assert_select 'tr>td', text: nil.to_s, count: 2
  end
end
