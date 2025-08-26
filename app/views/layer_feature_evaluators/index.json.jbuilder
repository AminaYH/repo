# frozen_string_literal: true

json.array! @layer_feature_evaluators,
            partial: "layer_feature_evaluators/layer_feature_evaluator",
            as: :layer_feature_evaluator
