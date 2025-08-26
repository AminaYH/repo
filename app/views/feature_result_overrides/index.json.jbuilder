# frozen_string_literal: true

json.array! @feature_result_overrides,
            partial: "feature_result_overrides/feature_result_override",
            as: :feature_result_override
