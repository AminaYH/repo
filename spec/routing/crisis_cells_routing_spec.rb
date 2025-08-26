# frozen_string_literal: true

require "rails_helper"

RSpec.describe CrisisCellsController, type: :routing do
  describe "routing" do
    it "routes to #index" do
      expect(get: "/crisis_cells").to route_to("crisis_cells#index")
    end

    it "routes to #new" do
      expect(get: "/crisis_cells/new").to route_to("crisis_cells#new")
    end

    it "routes to #show" do
      expect(get: "/crisis_cells/1").to route_to("crisis_cells#show", id: "1")
    end

    it "routes to #edit" do
      expect(get: "/crisis_cells/1/edit").to route_to("crisis_cells#edit", id: "1")
    end

    it "routes to #create" do
      expect(post: "/crisis_cells").to route_to("crisis_cells#create")
    end

    it "routes to #update via PUT" do
      expect(put: "/crisis_cells/1").to route_to("crisis_cells#update", id: "1")
    end

    it "routes to #update via PATCH" do
      expect(patch: "/crisis_cells/1").to route_to("crisis_cells#update", id: "1")
    end

    it "routes to #destroy" do
      expect(delete: "/crisis_cells/1").to route_to("crisis_cells#destroy", id: "1")
    end
  end
end
