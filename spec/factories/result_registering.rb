# frozen_string_literal: true

FactoryBot.define do
  factory :result_registering do
    forecast_bulletin { create :forecast_bulletin }
    layer_feature_evaluator { create :layer_feature_evaluator }
    result_data { Rack::Test::UploadedFile.new __FILE__ }
  end
end
