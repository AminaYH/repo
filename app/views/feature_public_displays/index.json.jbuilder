# frozen_string_literal: true

json.array! @feature_public_displays,
            partial: "feature_public_displays/feature_public_display",
            as: :feature_public_display
