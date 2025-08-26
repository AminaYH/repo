# frozen_string_literal: true

json.type "Feature"
json.geometry JSON.parse feature_threat["wgs_geometry"]
json.properties do
  json.id feature_threat.id
  if feature_threat.has_attribute? :axes_routiers_features_id
    json.axe_routier_feature_id feature_threat.axes_routiers_features_id
  end
end
