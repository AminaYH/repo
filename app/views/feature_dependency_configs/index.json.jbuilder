# frozen_string_literal: true

json.array! @feature_dependency_configs,
            partial: "feature_dependency_configs/feature_dependency_config",
            as: :feature_dependency_config
