# frozen_string_literal: true

require "rails_helper"

RSpec.describe ResultRegisteringsController, type: :routing do
  describe "routing" do
    it "routes to #index" do
      expect(get: "/forecastable_models/1/layer_feature_evaluators/2/result_registerings").to route_to(
        "result_registerings#index",
        forecastable_model_id: "1",
        layer_feature_evaluator_id: "2"
      )
    end

    it "routes to #new" do
      expect(get: "/forecastable_models/1/layer_feature_evaluators/2/result_registerings/new").to route_to(
        "result_registerings#new",
        forecastable_model_id: "1",
        layer_feature_evaluator_id: "2"
      )
    end

    it "routes to #show" do
      expect(get: "/forecastable_models/1/layer_feature_evaluators/2/result_registerings/1").to route_to(
        "result_registerings#show",
        forecastable_model_id: "1",
        layer_feature_evaluator_id: "2",
        id: "1"
      )
    end

    # it 'routes to #edit' do
    #   expect(get: '/forecastable_models/1/layer_feature_evaluators/2/result_registerings/1/edit').to route_to('result_registerings#edit',
    #                                                                                                           forecastable_model_id: '1', layer_feature_evaluator_id: '2',
    #                                                                                                           id: '1')
    # end

    it "routes to #create" do
      expect(post: "/forecastable_models/1/layer_feature_evaluators/2/result_registerings").to route_to(
        "result_registerings#create",
        forecastable_model_id: "1",
        layer_feature_evaluator_id: "2"
      )
    end

    # it 'routes to #update via PUT' do
    #   expect(put: '/forecastable_models/1/layer_feature_evaluators/2/result_registerings/1').to route_to('result_registerings#update',
    #                                                                                                      forecastable_model_id: '1', layer_feature_evaluator_id: '2',
    #                                                                                                      id: '1')
    # end

    # it 'routes to #update via PATCH' do
    #   expect(patch: '/forecastable_models/1/layer_feature_evaluators/2/result_registerings/1').to route_to('result_registerings#update',
    #                                                                                                        forecastable_model_id: '1', layer_feature_evaluator_id: '2',
    #                                                                                                        id: '1')
    # end

    it "routes to #destroy" do
      expect(delete: "/forecastable_models/1/layer_feature_evaluators/2/result_registerings/1").to route_to(
        "result_registerings#destroy",
        forecastable_model_id: "1",
        layer_feature_evaluator_id: "2",
        id: "1"
      )
    end
  end
end
