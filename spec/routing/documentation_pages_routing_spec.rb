# frozen_string_literal: true

require "rails_helper"

RSpec.describe DocumentationPagesController, type: :routing do
  describe "routing" do
    it "routes to #index" do
      expect(get: "/documentation_pages").to route_to("documentation_pages#index")
    end

    it "routes to #new" do
      expect(get: "/documentation_pages/new").to route_to("documentation_pages#new")
    end

    it "routes to #show" do
      expect(get: "/documentation_pages/1").to route_to("documentation_pages#show", id: "1")
    end

    it "routes to #edit" do
      expect(get: "/documentation_pages/1/edit").to route_to("documentation_pages#edit", id: "1")
    end

    it "routes to #create" do
      expect(post: "/documentation_pages").to route_to("documentation_pages#create")
    end

    it "routes to #update via PUT" do
      expect(put: "/documentation_pages/1").to route_to("documentation_pages#update", id: "1")
    end

    it "routes to #update via PATCH" do
      expect(patch: "/documentation_pages/1").to route_to("documentation_pages#update", id: "1")
    end

    it "routes to #destroy" do
      expect(delete: "/documentation_pages/1").to route_to("documentation_pages#destroy", id: "1")
    end
  end
end
