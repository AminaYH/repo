import React, { useState } from "react";
import { useMapStore } from "../../store";

import { Tooltip } from "../Tooltip";

import type {
  Map as MapStyle,
  MapLayerAbstraction,
  MapLayerMapBox,
} from "../../types";

const MapTools = ({
  style,
  layout,
  applyLayout,
  isMultiSelectionToolActivated,
  handleChangeMultiSelectionToolActivation,
}: {
  style: MapStyle | undefined;
  layout: MapLayerAbstraction[] | undefined;
  applyLayout: () => void;
  isMultiSelectionToolActivated: boolean;
  handleChangeMultiSelectionToolActivation: () => void;
}) => {
  const mapMode = useMapStore((state) => state.mapMode);
  const map = useMapStore((state) => state.map);
  const [isDynamicLayersVisible, setIsDynamicLayersVisible] = useState<boolean>(
    localStorage.getItem("dynamic-layers-visibility") !== "false"
  );
  const [isProviderLayersVisible, setIsProviderLayersVisible] =
    useState<boolean>(
      localStorage.getItem("provider-layers-visibility") !== "false"
    );
  const [background, setBackground] = useState(
    localStorage.getItem("background")
  );
  const [isTerrainVisible, setIsTerrainVisible] = useState<boolean>(
    localStorage.getItem("terrain-visibility") !== "false"
  );

  const handleChangeDynamicLayersVisibility = () => {
    if (!layout) return;
    setIsDynamicLayersVisible(!isDynamicLayersVisible);
    localStorage.setItem(
      "dynamic-layers-visibility",
      String(!isDynamicLayersVisible)
    );
    const dynamicLayers = layout.filter(
      (layer) => layer.layerType === "dynamic"
    );
    dynamicLayers?.forEach((dynamiclayer) => {
      dynamiclayer.visible = !isDynamicLayersVisible;
    });
    applyLayout();
  };

  const handleChangeProviderLayersVisibility = () => {
    if (!layout) return;
    setIsProviderLayersVisible(!isProviderLayersVisible);
    localStorage.setItem(
      "provider-layers-visibility",
      String(!isProviderLayersVisible)
    );
    const providerLayers = layout.filter(
      (layer) => layer.layerType === "provider"
    );
    providerLayers?.forEach((providerLayer) => {
      providerLayer.visible = !isProviderLayersVisible;
    });
    applyLayout();
  };

  const getAltiSource = () => {
    if (!style) return undefined;
    return Object.keys(style.sources).find(
      (source) => style.sources[source].type === "raster-dem"
    );
  };
  const handleChangeTerrainVisibility = () => {
    if (!layout || !style) return;
    setIsTerrainVisible(!isTerrainVisible);
    localStorage.setItem("terrain-visibility", String(!isTerrainVisible));
    const altiSource = getAltiSource();
    if (!altiSource) return;

    map?.setTerrain(!isTerrainVisible ? { source: altiSource } : null);
  };

  const handleChangeBackground = (layer: MapLayerMapBox) => {
    if (!layout || !style) return;
    localStorage.setItem("background", layer.id);
    setBackground(layer.id);
    const backGroundLayers = layout.filter(
      (layer) => layer.layerType === "background"
    );
    backGroundLayers.forEach((backgroundLayer) => {
      if (backgroundLayer.id === layer.id) {
        backgroundLayer.visible = true;
      } else {
        backgroundLayer.visible = false;
      }
    });
    applyLayout();
  };

  return (
    <div id="background-layers">
      <div>
        <Tooltip
          text={`${
            isDynamicLayersVisible ? "Cacher" : "Afficher"
          } les couches dynamiques`}
        >
          <div
            className={
              "visibility-button maplibregl-ctrl maplibregl-ctrl-group " +
              (!isDynamicLayersVisible ? "de-activated" : "")
            }
            onClick={() => handleChangeDynamicLayersVisibility()}
          >
            <i className="fas fa-building"></i>
          </div>
        </Tooltip>
        <Tooltip
          text={`${
            isProviderLayersVisible ? "Cacher" : "Afficher"
          } les stations de référence`}
        >
          <div
            className={
              "visibility-button maplibregl-ctrl maplibregl-ctrl-group " +
              (!isProviderLayersVisible ? "de-activated" : "")
            }
            onClick={() => handleChangeProviderLayersVisibility()}
          >
            <i className="fas fa-chart-line"></i>
          </div>
        </Tooltip>
        {getAltiSource() && (
          <Tooltip
            text={`${isTerrainVisible ? "Cacher" : "Afficher"} l'élévation`}
          >
            <div
              className={
                "visibility-button maplibregl-ctrl maplibregl-ctrl-group " +
                (!isTerrainVisible ? "de-activated" : "")
              }
              onClick={() => handleChangeTerrainVisibility()}
            >
              <i className="fas fa-mountain" style={{ fontSize: 16 }}></i>
            </div>
          </Tooltip>
        )}
        {mapMode === "selection" && (
          <Tooltip text={"Lasso de selection"}>
            <div
              className={
                "multi-select-button maplibregl-ctrl maplibregl-ctrl-group " +
                (isMultiSelectionToolActivated ? "activated" : "")
              }
              onClick={() => handleChangeMultiSelectionToolActivation()}
            >
              <i className="fas fa-circle-notch"></i>
            </div>
          </Tooltip>
        )}
      </div>
      {style?.layers
        ?.filter((l) => l["layer-type"] === "background")
        .map((l) => {
          return (
            <Tooltip text={`${l.name}`} key={l.id}>
              <div
                className={
                  "background-layer" + (l.id === background ? " selected" : "")
                }
                onClick={() => handleChangeBackground(l as MapLayerMapBox)}
              >
                <img
                  src={style.sources[l.source].tiles[0]
                    .replace("{z}", "15")
                    .replace("{x}", "16602")
                    .replace("{y}", "11253")}
                />
              </div>
            </Tooltip>
          );
        })}
    </div>
  );
};

export default MapTools;
