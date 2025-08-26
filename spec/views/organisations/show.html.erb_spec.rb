# frozen_string_literal: true

require "rails_helper"

RSpec.describe "organisations/show", :skip, type: :view do
  skip "To be review"
  before do
    assign(
      :organisation,
      Organisation.create!(
        name: "Name",
        workspace: "Workspace",
        license: "License",
        nb_users: 2,
        nb_admins: 3
      )
    )
  end

  it "renders attributes in <p>" do
    render
    expect(rendered).to match(/Name/)
    expect(rendered).to match(/Workspace/)
    expect(rendered).to match(/License/)
    expect(rendered).to match(/2/)
    expect(rendered).to match(/3/)
  end
end
