# Layers

Layers are the main data structure of the application. Each layer is a set of geographic features.

Layers can be styled by `LayerStyle`, which contains one or many `LayerStyleRule`. Style format is heavily based on [Geostyler](https://geostyler.org/).

## Data structure

```mermaid
classDiagram
Road --|> FeatureClass
FeatureClass "*" --> "1" Layer
Layer "*" --> "1" Map
Layer "*" --> "1" LayerSource
Layer "*" --> "1" LayerType
LayerStyle "*" --> "1" Layer
LayerStyleRule "*" --> "1" LayerStyle
```
