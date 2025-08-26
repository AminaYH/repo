# frozen_string_literal: true

require "rails_helper"

RSpec.describe ForecastBulletinsController, type: :routing do
  describe "routing" do
    it "routes to #index" do
      expect(get: "forecast_bulletins").to route_to("forecast_bulletins#index")
    end

    it "routes to #new" do
      expect(get: "forecast_bulletins/new").to route_to("forecast_bulletins#new")
    end

    it "routes to #show" do
      expect(get: "forecast_bulletins/1").to route_to("forecast_bulletins#show", id: "1")
    end

    it "routes to #edit" do
      expect(get: "forecast_bulletins/1/edit").to route_to("forecast_bulletins#edit", id: "1")
    end

    it "routes to #create" do
      expect(post: "forecast_bulletins").to route_to("forecast_bulletins#create")
    end

    it "routes to #update via PUT" do
      expect(put: "forecast_bulletins/1").to route_to("forecast_bulletins#update", id: "1")
    end

    it "routes to #update via PATCH" do
      expect(patch: "forecast_bulletins/1").to route_to("forecast_bulletins#update", id: "1")
    end

    it "routes to #destroy" do
      expect(delete: "forecast_bulletins/1").to route_to("forecast_bulletins#destroy", id: "1")
    end
  end
end
