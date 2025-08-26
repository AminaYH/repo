# frozen_string_literal: true

require "rails_helper"

RSpec.describe "feature_result_overrides/show" do
  before do
    @feature_result_override = assign(
      :feature_result_override,
      FeatureResultOverride.create!(
        is_functional: false,
        details: "",
        overridden_by: create(:user)
      )
    )
  end

  it "renders attributes in <p>" do
    render
    expect(rendered).to match(/false/)
    expect(rendered).to match(//)
    expect(rendered).to match(//)
  end
end
