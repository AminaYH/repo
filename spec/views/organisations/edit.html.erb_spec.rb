# frozen_string_literal: true

require "rails_helper"

RSpec.describe "organisations/edit", :skip, type: :view do
  skip "To be review"
  let :organisation do
    Organisation.create! name: "MyString", workspace: "MyString", license: "MyString", nb_users: 1, nb_admins: 1
  end

  before { assign :organisation, organisation }

  it "renders the edit organisation form" do
    render

    assert_select "form[action=?][method=?]", organisation_path(organisation), "post" do
      assert_select "input[name=?]", "organisation[name]"

      assert_select "input[name=?]", "organisation[workspace]"

      assert_select "input[name=?]", "organisation[license]"

      assert_select "input[name=?]", "organisation[nb_users]"

      assert_select "input[name=?]", "organisation[nb_admins]"
    end
  end
end
