# frozen_string_literal: true

json.extract! @feature, *@feature.public_feature_names
json.extract! @feature.configuration,
              :criticality,
              :hazard_limitation,
              :affected_population,
              :affected_population_attributes,
              :repair_cost,
              :repair_delay,
              :organigram,
              :comments
