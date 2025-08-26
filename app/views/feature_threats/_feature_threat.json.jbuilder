# frozen_string_literal: true

json.extract! feature_threat, :id, :scenario_id, :reparation_cost, :time_for_repair, :image_impact, :impact
json.label feature_threat.label
json.layer_id feature_threat.layer_id
json.criticality feature_threat["criticality"]
json.commune feature_threat["commune"]
json.feature json.partial! partial: "features/feature",
                           locals: {
                             feature: feature_threat,
                             public_names: @layer.feature_public_displays.pluck(:column_name)
                           }
