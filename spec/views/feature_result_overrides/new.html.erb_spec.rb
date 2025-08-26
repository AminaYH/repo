# frozen_string_literal: true

require "rails_helper"

RSpec.describe "feature_result_overrides/new" do
  before do
    assign(
      :feature_result_override,
      FeatureResultOverride.new(
        is_functional: false,
        details: "",
        overridden_by: create(:user)
      )
    )
  end

  it "renders new feature_result_override form" do
    render

    assert_select "form[action=?][method=?]", feature_result_overrides_path, "post" do
      assert_select "input[name=?]", "feature_result_override[is_functional]"

      assert_select "input[name=?]", "feature_result_override[details]"

      assert_select "input[name=?]", "feature_result_override[overridden_by_id]"
    end
  end
end
