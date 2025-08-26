# frozen_string_literal: true

require "rails_helper"

RSpec.describe FeaturePublicDisplaysController, type: :routing do
  describe "routing" do
    it "routes to #index" do
      expect(get: "/layers/1/feature_public_displays").to route_to("feature_public_displays#index", layer_id: "1")
    end

    it "routes to #new" do
      expect(get: "/layers/1/feature_public_displays/new").to route_to("feature_public_displays#new", layer_id: "1")
    end

    it "routes to #show" do
      expect(get: "/layers/1/feature_public_displays/1").to route_to(
        "feature_public_displays#show",
        id: "1",
        layer_id: "1"
      )
    end

    it "routes to #edit" do
      expect(get: "/layers/1/feature_public_displays/1/edit").to route_to(
        "feature_public_displays#edit",
        id: "1",
        layer_id: "1"
      )
    end

    it "routes to #create" do
      expect(post: "/layers/1/feature_public_displays").to route_to("feature_public_displays#create", layer_id: "1")
    end

    it "routes to #update via PUT" do
      expect(put: "/layers/1/feature_public_displays/1").to route_to(
        "feature_public_displays#update",
        id: "1",
        layer_id: "1"
      )
    end

    it "routes to #update via PATCH" do
      expect(patch: "/layers/1/feature_public_displays/1").to route_to(
        "feature_public_displays#update",
        id: "1",
        layer_id: "1"
      )
    end

    it "routes to #destroy" do
      expect(delete: "/layers/1/feature_public_displays/1").to route_to(
        "feature_public_displays#destroy",
        id: "1",
        layer_id: "1"
      )
    end
  end
end
