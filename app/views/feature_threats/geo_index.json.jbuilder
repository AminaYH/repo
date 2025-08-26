# frozen_string_literal: true

json.type "FeatureCollection"
json.features @feature_threats, partial: "feature_threats/feature_threat_with_geodetails", as: :feature_threat
