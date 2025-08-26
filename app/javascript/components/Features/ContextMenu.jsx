import React, { useState, useContext, useEffect } from "react";
import Overlay from "ol/Overlay";
import GeoJSON from "ol/format/GeoJSON";
import { getCenter } from "ol/extent";
import { MapContext } from "../ol/mapContext";
import BottomBar from "../BottomBar";
import useCurrentUser from "../Users/CurrentUser";

const FeatureContextMenu = ({ feature }) => {
  const map = useContext(MapContext);
  const [overlay, setOverlay] = useState();

  const setFeatureOverlay = () => {
    const overlay = new Overlay({
      positioning: "center-left",
      element: document.getElementById("marker"),
      stopEvent: true,
    });
    const f = new GeoJSON().readFeature(feature, {
      featureProjection: map.getView().getProjection(),
    });
    overlay.setPosition(getCenter(f.getGeometry().getExtent()));
    setOverlay(overlay);
  };

  const addOverlay = (new_overlay) => {
    if (new_overlay) {
      map.addOverlay(new_overlay);
    }
  };

  const removeOverlay = (overlay) => overlay && map.removeOverlay(overlay);

  useEffect(() => {
    addOverlay(overlay);
    return () => removeOverlay(overlay);
  }, [overlay]);

  useEffect(() => {
    if (!feature) {
      removeOverlay(overlay);
    } else {
      setFeatureOverlay();
    }
  }, [feature]);

  return null;
};

export default FeatureContextMenu;
