# frozen_string_literal: true

# json.extract! @feature, :label
json.extract! @feature.configuration,
              :criticality,
              :hazard_limitation,
              :affected_population_attributes,
              :repair_cost,
              :affected_population,
              :repair_delay
json.contacts @feature.configuration.contacts.map(&:as_text).join "; "
json.action_plans @feature.configuration.action_plans_attributes(@layer.organisation).map(&:name).join "; "
json.extract! @feature.configuration, :organigram, :comments
