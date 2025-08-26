# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Documentations", type: :request do
  include Devise::Test::IntegrationHelpers
  before { sign_in create(:user) }

  xdescribe "GET /index" do
    it "returns http success" do
      get "/documentation/index"
      expect(response).to have_http_status(:success)
    end
  end
end
