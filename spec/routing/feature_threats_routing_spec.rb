# frozen_string_literal: true

require "rails_helper"

RSpec.describe FeatureThreatsController do
  describe "routing" do
    it "routes to #index" do
      expect(get: "/layers/1/feature_threats").to route_to("feature_threats#index", layer_id: "1")
    end

    # it "routes to #show" do
    #   expect(get: "/layers/1/feature_threats/1").to route_to("feature_threats#show", id: "1")
    # end

    # it "routes to #create" do
    #   expect(post: "/layers/1/feature_threats").to route_to("feature_threats#create")
    # end

    # it "routes to #update via PUT" do
    #   expect(put: "/layers/1/feature_threats/1").to route_to("feature_threats#update", id: "1")
    # end

    # it "routes to #update via PATCH" do
    #   expect(patch: "/layers/1/feature_threats/1").to route_to("feature_threats#update", id: "1")
    # end

    # it "routes to #destroy" do
    #   expect(delete: "/layers/1/feature_threats/1").to route_to("feature_threats#destroy", id: "1")
    # end
  end
end
