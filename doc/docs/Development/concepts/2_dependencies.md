# Dependencies

## Concept

A layer's feature may be dependent of :

- Another layer's feature
- A forecastable model entry

A feature is said dependent when its state changes as its dependency's state changes.

## Class diagram

```mermaid
classDiagram
FeatureClass "*" --> "*" FeatureDependency
Layer "1" --> "*" FeatureDependencyConfig
FeatureDependencyMapping "*" --> "1" FeatureDependencyConfig
FeatureDependency "*" --> "1" FeatureDependencyMapping
```

## FeatureClass

A dynamically created class as a geolocalized set of objects is uploaded into Projections.
This class contains features, which usually are displayed on a map.

## FeatureDependencyConfig

This model defines the relationship between the features of two layers. It defineds the mapping between a `feature_attribute` of a layer `layer_id` and a `dependency_attribute` of a layer `dependency_id`.

```ruby
#<FeatureDependencyConfig:0x0000561d1ad9e710
 id: 3,
 layer_id: 7,
 feature_attribute: "id_station_hydro",
 dependency_id: 4,
 dependency_attribute: "ogc_fid">
 created_at: Sun, 12 Dec 2021 16:47:43 UTC +00:00,
 updated_at: Sun, 12 Dec 2021 16:47:43 UTC +00:00,
```

## FeatureDependencyMapping

Seems not used anymore

## FeatureDependency

Seems not used anymore
