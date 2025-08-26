# Layer style

Layer style is the way a layer is displayed on a map. It is composed of one or many `LayerStyleRule`. It is based on [Geostyler](https://geostyler.org/).

When a layer is created, a default style is created.

Each time a alyer style is updated:

1. Images are generated for each layer style rule, if needed

   1. Images are converted from SVG to PNG
   2. Images are colored
      - with the layer style icon color if layer is static
      - with period colors if layer is dynamic

2. A default image is generated for the layer
