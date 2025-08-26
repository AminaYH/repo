import React, { useEffect } from "react";
import MapboxDraw from "@mapbox/mapbox-gl-draw";
import type { Map } from "maplibre-gl";

MapboxDraw.constants.classes.CONTROL_BASE = "maplibregl-ctrl";
MapboxDraw.constants.classes.CONTROL_PREFIX = "maplibregl-ctrl-";
MapboxDraw.constants.classes.CONTROL_GROUP = "maplibregl-ctrl-group";

const MapDrawer = ({
  map,
  isMapLoaded,
}: {
  map: Map;
  isMapLoaded: boolean;
}) => {
  useEffect(() => {
    if (!isMapLoaded) return;
    const draw = new MapboxDraw({
      displayControlsDefault: false,
      controls: {
        polygon: true,
        trash: true,
      },
    });
    map.addControl(draw);
  }, [isMapLoaded]);

  return <div></div>;
};

export default MapDrawer;
