# frozen_string_literal: true

require "rails_helper"

RSpec.describe "organisations/index", :skip, type: :view do
  skip "To be review"
  before do
    assign(
      :organisations,
      [
        Organisation.create!(name: "Name", workspace: "Workspace", license: "License", nb_users: 2, nb_admins: 3),
        Organisation.create!(name: "Name", workspace: "Workspace", license: "License", nb_users: 2, nb_admins: 3)
      ]
    )
  end

  it "renders a list of organisations" do
    skip "To be review"
    render
    cell_selector = Rails::VERSION::STRING >= "7" ? "div>p" : "tr>td"
    assert_select cell_selector, text: Regexp.new("Name".to_s), count: 2
    assert_select cell_selector, text: Regexp.new("Workspace".to_s), count: 2
    assert_select cell_selector, text: Regexp.new("License".to_s), count: 2
    assert_select cell_selector, text: Regexp.new(2.to_s), count: 2
    assert_select cell_selector, text: Regexp.new(3.to_s), count: 2
  end
end
