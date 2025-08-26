# frozen_string_literal: true

require "rails_helper"

RSpec.describe "feature_result_overrides/edit" do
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

  it "renders the edit feature_result_override form" do
    render

    assert_select "form[action=?][method=?]", feature_result_override_path(@feature_result_override), "post" do
      assert_select "input[name=?]", "feature_result_override[is_functional]"

      assert_select "input[name=?]", "feature_result_override[details]"

      assert_select "input[name=?]", "feature_result_override[overridden_by_id]"
    end
  end
end
