import React, { useState, useEffect, useRef, useMemo } from "react";
import {
  useMapStore,
  useSelectionStore,
  useProjectionStore,
} from "../../store";
import MaplibreGl from "maplibre-gl";
import type {
  Map as MaplibreGLType,
  Popup as PopupType,
  Marker as MarkerType,
} from "maplibre-gl";
import "maplibre-gl/dist/maplibre-gl.css";
import {
  TerraDraw,
  TerraDrawRenderMode,
  TerraDrawFreehandMode,
  ValidateNotSelfIntersecting,
} from "terra-draw";
import { TerraDrawMapLibreGLAdapter } from "terra-draw-maplibre-gl-adapter";
import turf from "turf";

import {
  MaplibreExportControl,
  Size,
  PageOrientation,
} from "@watergis/maplibre-gl-export";
import axios from "axios";

import { ImageLoader, MapImageHandler } from "./MapImageHandler";
import MapTools from "./MapTools";
import { toMapBoxCase } from "../Utils";
import markerSVG from "../marker.svg";

import type {
  ForecastFeatureResults,
  ScenarioFeatureResults,
  Hazard,
  HazardDisplayInterval,
  StakeGeometry,
  ProjectionType,
  Map as MapStyle,
  MapLayerAbstraction,
  MapMarkerType,
  Placemark,
  Resources,
  PhotosByPlacemark,
} from "../../types";
import MapStakeGeometryEditor from "./MapStakeGeometryEditor";

import MapResourcesDisplay, { useVehicleWebSocket } from "./ResourcesDisplay";
import { MapRoutingDrawer } from "./MapRoutingDrawer";

let prevSelected = [];
const historySelected = [];

const Map = ({
  organisationId,
  style,
  layout,
  forecastFeatureResults,
  scenarioFeatureResults,
  stakeGeometry,
  hazard,
  hazardTime,
  timeIntervals,
  showHazardTooltip,
  setIsMulti,
  mapMarkerAbstraction,
  ressources,
  onLoaded,
}: {
  organisationId: string | undefined;
  style: MapStyle | undefined;
  layout: MapLayerAbstraction[];
  forecastFeatureResults?: ForecastFeatureResults | undefined;
  scenarioFeatureResults?: ScenarioFeatureResults | undefined;
  stakeGeometry?: StakeGeometry | undefined;
  hazard?: Hazard | undefined;
  hazardTime?: number;
  timeIntervals?: HazardDisplayInterval[];
  showHazardTooltip?: boolean;
  setIsMulti: (isMulti: boolean) => void;
  mapMarkerAbstraction: Record<MapMarkerType, boolean>;
  ressources: Resources | undefined;
  onLoaded?: () => void;
}) => {
  const setMap = useMapStore((state) => state.setMap);
  const setSelectedStakes = useSelectionStore(
    (state) => state.setSelectedStakes
  );

  const setSelectedStakesFiltered = useSelectionStore(
    (state) => state.setSelectedStakesFiltered
  );
  const updatedStake = useSelectionStore((state) => state.updatedStake);
  const hoveredStakes = useSelectionStore((state) => state.hoveredStakes);
  const selectedProjection = useProjectionStore(
    (state) => state.selectedProjection
  );
  const selected = useSelectionStore((state) => state.selected);
  const mapRef = useRef<MaplibreGLType | null>(null);
  const multiSelectTool = useRef();

  const markerRef = useRef<MarkerType | null>(null);
  const svgImageRef = useRef<HTMLImageElement | null>(null);
  const linkedStakesRef = useRef({});

  const timeIntervalsRef = useRef<HazardDisplayInterval[] | undefined>([]);
  const selectedProjectionTypeRef = useRef<ProjectionType | undefined>(
    undefined
  );

  const [mapLoaded, setMapLoaded] = useState<boolean>(false);
  const [prevErr, setPrevErr] = useState<string>();
  const [popup, setPopup] = useState<PopupType>();
  const [isMultiSelectionToolActivated, setIsMultiSelectionToolActivated] =
    useState(false);
  const [placemarks, setPlacemarks] = useState<Placemark[]>([]);
  const [imageMarkers, setImageMarkers] = useState<MaplibreGl.Marker[]>([]);
  const [vehicles, setVehicles] = useState<MaplibreGl.Marker[]>([]);
  const [assets, setAssets] = useState<MaplibreGl.Marker[]>([]);
  const [shelters, setshelters] = useState<MaplibreGl.Marker[]>([]);
  const isEditingRef = useRef(false);

  const [photos, setPhotos] = useState<PhotosByPlacemark>({});
  const isRoutingRef = useRef(false);
  const vehiclesRef = useRef(vehicles);
  const [startCoord, setStartCoord] = useState<{
    lng: number;
    lat: number;
  } | null>(null);

  const popupRef = useRef<MaplibreGl.Popup | null>(null);
  const [vehicleId, setVehicleId] = useState<string | null>(null);

  useEffect(() => {
    if (popup)
      if (showHazardTooltip) popup.removeClassName("never");
      else popup.addClassName("never");
  }, [showHazardTooltip]);

  useEffect(() => {
    vehiclesRef.current = vehicles;
  }, [vehicles]);

  useVehicleWebSocket(setVehicles);

  const showLegendTime = useMemo(() => {
    return (
      selectedProjection?.type === "forecast" &&
      hazard?.displayIntervals &&
      hazard?.displayIntervals?.length > 0
    );
  }, [selectedProjection, hazard]);

  useEffect(() => {
    if (popup)
      if (showHazardTooltip) popup.removeClassName("never");
      else popup.addClassName("never");
  }, [showHazardTooltip]);

  let container = document.createElement("div");

  const calcState = (k, v) => {
    const state = {};
    if (Array.isArray(v)) {
      state["featureResultOverrideId"] = v[0];
      state["base_dys_in"] = v[1];
      if (v[0] === false) {
        state["dys_in"] = 0;
      } else {
        state["dys_in"] = undefined;
      }
    } else state["dys_in"] = v;

    return state;
  };

  useEffect(() => {
    const map = mapRef.current;
    if (!updatedStake) return;
    const layer = style?.layers.find(
      (layer) => layer.id.toString() === updatedStake.layerId.toString()
    );
    if (!layer) return;
    if (
      layer.name == "Zones de baignade" ||
      layer.name == "EPCI" ||
      layer.name == "Département"
    ) {
      map
        .getSource(layer["source"])
        .setTiles(style?.sources[layer["source"]].tiles);
      return;
    }
    const lid = updatedStake.layerId.split("-").reverse()[0];
    forecastFeatureResults[lid][updatedStake.id] = (({
      dys_in,
      base_dys_in,
    }) => [dys_in !== 0, base_dys_in])(updatedStake);
    map.setFeatureState(
      {
        source: layer["source"],
        sourceLayer: layer["source-layer"],
        id: updatedStake.id,
      },
      (({ dys_in, base_dys_in, featureResultOverrideId }) => ({
        dys_in,
        base_dys_in,
        featureResultOverrideId,
      }))(updatedStake)
    );
  }, [updatedStake]);

  useEffect(() => {
    const map = mapRef.current;
    if (!mapLoaded || !forecastFeatureResults) return;

    const getStates = (layer_id) => {
      const layer =
        style?.layers.find((layer) =>
          layer.id.startsWith(layer_id + "-imp-")
        ) || style?.layers.find((layer) => layer.id === layer_id);
      if (!layer) return { layer: undefined, layerStates: {} };
      const lid = layer.id.startsWith(layer_id + "-imp-")
        ? layer.id.replace(layer_id + "-imp-", "")
        : layer_id;
      return { layer, layerStates: forecastFeatureResults[lid] };
    };

    for (const layer_id in forecastFeatureResults) {
      const { layer, layerStates } = getStates(layer_id);
      if (!layer) return;
      for (const [k, v] of Object.entries(layerStates)) {
        const selector = {
          source: layer["source"],
          sourceLayer: layer["source-layer"],
          id: k,
        };
        const state = calcState(k, v);
        map?.setFeatureState(selector, state);
      }
    }
    return () => {
      for (const layer_id in forecastFeatureResults) {
        const { layer, layerStates } = getStates(layer_id);
        if (!layer) return;
        for (const k of Object.keys(layerStates)) {
          map?.setFeatureState(
            {
              source: layer["source"],
              sourceLayer: layer["source-layer"],
              id: k,
            },
            { dys_in: undefined }
          );
        }
      }
    };
  }, [forecastFeatureResults, mapLoaded]);

  useEffect(() => {
    const map = mapRef.current;
    if (
      !map ||
      !mapLoaded ||
      !scenarioFeatureResults ||
      scenarioFeatureResults.length === 0
    )
      return;

    const sourceId = "scenario-feature-results-source";
    const layerId = "scenario-feature-results-layer";

    const filteredFeatures = scenarioFeatureResults.features.filter(
      (feature) => feature.properties.axeRoutierFeatureId !== undefined
    );

    if (filteredFeatures.length === 0) return;

    const linkedStakes = filteredFeatures.reduce((acc, feature) => {
      if (!acc[feature.properties.axeRoutierFeatureId]) {
        acc[feature.properties.axeRoutierFeatureId] = [];
      }
      acc[feature.properties.axeRoutierFeatureId].push({
        source: sourceId,
        id: feature.properties.id,
      });
      return acc;
    }, {});

    linkedStakesRef.current = linkedStakes;

    const geoJsonData = {
      type: "FeatureCollection",
      features: filteredFeatures,
    };

    map.addSource(sourceId, {
      type: "geojson",
      data: geoJsonData,
      promoteId: "id",
    });

    map.addLayer({
      id: layerId,
      type: "line",
      source: sourceId,
      paint: {
        "line-color": "#ed7028",
        "line-width": [
          "case",
          ["boolean", ["feature-state", "selected"], false],
          4,
          2,
        ],
        "line-opacity": [
          "case",
          [
            "any",
            ["boolean", ["feature-state", "selected"], false],
            ["boolean", ["feature-state", "hover"], false],
          ],
          1,
          0,
        ],
      },
    });

    selectStakes(prevSelected, mapRef.current);

    return () => {
      if (!map) return;
      if (map.getLayer(layerId)) {
        map.removeLayer(layerId);
      }

      if (map.getSource(sourceId)) {
        map.removeSource(sourceId);
      }
    };
  }, [scenarioFeatureResults, mapLoaded]);

  useEffect(() => {
    const map = mapRef.current;
    if (!map || !mapLoaded) return;
    if (!selected) {
      if (map) handleSelection([], map);
      return;
    }

    if (
      forecastFeatureResults &&
      forecastFeatureResults[selected.layerId] &&
      forecastFeatureResults[selected.layerId][selected.id] !== undefined
    ) {
      selected.state = calcState(
        selected.id.toString(),
        forecastFeatureResults[selected.layerId][selected.id]
      );
    }

    if (typeof selected.properties.bounding_box === "string")
      selected.properties.bounding_box = selected.properties.bounding_box
        .split(",")
        .map((c) => c.split(" ").map((a) => parseFloat(a)));

    handleSelection([selected], map);
  }, [selected]);

  const applyLayout = () => {
    const map = mapRef.current;
    if (!map) return;
    layout
      .filter((l) => l.id.indexOf("-imp-") >= 0)
      .forEach((l) => {
        l.visible =
          (selectedProjection?.type === "forecast" &&
            layout.find((parent) => parent.id == l.id.split("-")[0])
              ?.visible) ||
          false;
      });
    for (const l of layout) {
      if (l.id === "routeLine") continue;
      map.setLayoutProperty(l.id, "visibility", l.visible ? "visible" : "none");
      map.setFilter(l.id, l.filter);
    }
  };

  const applyIntervalsStyle = () => {
    const map = mapRef.current;
    if (!map || !mapLoaded || !timeIntervals) return;
    if (selectedProjection?.type === "forecast") {
      const dysInBaseDefinition = [
        "let",
        "dys_in",
        ["number", ["feature-state", "dys_in"], 9999],
      ];

      style?.layers
        .filter(
          (l) =>
            ["stake", "dynamic"].includes(l["layer-type"] as string) &&
            l.type != "fill-extrusion"
        )
        .forEach((l) => {
          const originalPaint = { ...l.paint };
          const defaultOpacity = originalPaint[`${l.type}-opacity`] || 0.5;
          const timeIntervalPaintOpacityCases: any[] = [];
          timeIntervals.forEach((interval) => {
            timeIntervalPaintOpacityCases.push(
              [
                "all",
                ["<=", ["var", "dys_in"], interval.to],
                ["==", ["feature-state", "hover"], true],
              ],
              interval.checked ? 0.8 : 0,
              [
                "all",
                ["<=", ["var", "dys_in"], interval.to],
                ["!=", ["feature-state", "hover"], true],
              ],
              interval.checked ? Math.max(defaultOpacity, 0.5) : 0
            );
          });
          if (l.type !== "symbol") {
            map.setPaintProperty(l.id, `${l.type}-opacity`, [
              ...dysInBaseDefinition,
              ["case", ...timeIntervalPaintOpacityCases, defaultOpacity],
              // the last default would never happen as dys_in has a default value
            ]);
          } else {
            const prefixes = ["icon", "text"];
            if (timeIntervalPaintOpacityCases.length)
              prefixes.forEach((prefix) => {
                map.setPaintProperty(l.id, `${prefix}-opacity`, [
                  ...dysInBaseDefinition,
                  ["case", ...timeIntervalPaintOpacityCases, defaultOpacity],
                  // the last default would never happen as dys_in has a default value
                ]);
              });
          }
        });
    } else {
      layout
        .filter((l) => l.selectable)
        .forEach((l) => {
          const layer = style?.layers.find((la) => la.id === l.id);
          if (!layer) return;
          if (layer.type !== "symbol") {
            map.setPaintProperty(
              l.id,
              l.geomtype + "-opacity",
              layer.paint[l.geomtype + "-opacity"]
            );
          } else {
            const prefixes = ["icon", "text"];
            prefixes.forEach((prefix) => {
              map.setPaintProperty(
                l.id,
                prefix + "-opacity",
                layer.paint[l.geomtype + "-opacity"]
              );
            });
          }
        });
    }
  };

  useEffect(() => {
    // Updating refs so that their values are available in the handle click function
    timeIntervalsRef.current = timeIntervals;
    selectedProjectionTypeRef.current = selectedProjection?.type;

    applyIntervalsStyle();
  }, [timeIntervals, selectedProjection, mapLoaded]);

  useEffect(() => {
    const map = mapRef.current;
    if (!map || !mapLoaded || !selectedProjection) return;

    for (const l of map.getLayersOrder()) {
      if (l.startsWith("forecast")) {
        map.removeLayer(l);
        map.removeSource(l);
      }
    }

    const position = (
      style?.layers.filter((l) => l["layer-type"] != "background")[0] || {
        id: undefined,
      }
    ).id;

    if (selectedProjection.type === "multi-scenario")
      for (const scenario of selectedProjection.scenarios)
        addForecastLayer(scenario, position);
    else addForecastLayer(selectedProjection, position);

    filterForecastInterval(0);
    applyLayout();
  }, [selectedProjection, hazard, mapLoaded]);

  const addForecastLayer = (selectedProjection, position) => {
    const map = mapRef.current;
    if (!map || !selectedProjection?.layer) return;

    if (Array.isArray(selectedProjection.url))
      for (const i in selectedProjection.url) {
        const key =
          "forecast-" + (i * 12).toString() + "-" + selectedProjection.id;
        map.addSource(key, {
          type: "vector",
          tiles: selectedProjection.tiles[i],
          url: selectedProjection.url[i],
        });
        map.addLayer(
          {
            id: key,
            source: key,
            "source-layer": selectedProjection.layerName[i],
            type: "fill",
            paint: {
              "fill-opacity": 0.3,
            },
          },
          position
        );

        map.on("mouseenter", key, () => {
          popup?.removeClassName("invisible");
        });
        map.on("mouseleave", key, () => {
          popup?.addClassName("invisible");
        });

        for (const styleKey in hazard?.layerPaint)
          map.setPaintProperty(
            key,
            toMapBoxCase(styleKey),
            hazard.layerPaint[styleKey]
          );
      }
    else {
      const key = "forecast-" + selectedProjection.id;
      map.addSource(key, {
        type: "vector",
        tiles: selectedProjection.tiles,
        url: selectedProjection.url,
      });
      map.addLayer(
        {
          id: key,
          source: key,
          "source-layer": selectedProjection.layerName,
          type: "fill",
          paint: {
            "fill-opacity": 0.3,
          },
        },
        position
      );

      map.on("mouseenter", key, () => {
        popup?.removeClassName("invisible");
      });
      map.on("mouseleave", key, () => {
        popup?.addClassName("invisible");
      });

      for (const styleKey in hazard?.layerPaint)
        map.setPaintProperty(
          key,
          toMapBoxCase(styleKey),
          hazard.layerPaint[styleKey]
        );
    }
  };

  const filterForecastInterval = (interval) => {
    const map = mapRef.current;
    if (!map) return;
    // map.setFilter('forecast', null);
    for (const l of map.getLayersOrder())
      if (l.startsWith("forecast"))
        map.setFilter(l, ["==", ["get", "timestep"], interval]);
  };

  useEffect(() => {
    const map = mapRef.current;
    if (
      !mapLoaded ||
      !selectedProjection ||
      (selectedProjection.type === "scenario" && !selectedProjection.layer)
    )
      return;
    if (
      selectedProjection.type === "scenario" ||
      selectedProjection.type === "multi-scenario"
    ) {
      if (!map) return;
      for (const l of map.getLayersOrder())
        if (l.startsWith("forecast")) map.setFilter(l, null);
      return;
    }
    filterForecastInterval(hazardTime);
  }, [hazardTime, selectedProjection, mapLoaded]);

  useEffect(() => {
    if (!mapLoaded) return;

    applyLayout();
  }, [layout, mapLoaded]);

  const loadSymbols = (map, style) => {
    style.layers
      .filter((l) => l.type === "symbol")
      .map((l) => l.layout["icon-image"])
      .forEach((u) => ImageLoader(u, map));
  };

  let hash = window.location.hash;

  const buildMap = () => {
    if (!style) return <div />;

    const prevErr = false;
    window.onerror = (message, source, lineno, colno, error) => {
      const errString = JSON.stringify(error);
      if (errString === prevErr) return;

      setPrevErr(errString);
    };
    style["maxPitch"] = 85;
    const newMap = new MaplibreGl.Map({
      attributionControl: false,
      logoPosition: "bottom-left",
      container: container,
      style: style,
      hash: true,
      center: [style.longitude, style.latitude],
      zoom: style.defaultZoom,
    });

    loadSymbols(newMap, style);

    newMap.setMinZoom(5);

    newMap.addControl(
      new MaplibreGl.AttributionControl({
        compact: true,
      })
    );

    const nav = new MaplibreGl.NavigationControl({
      visualizePitch: true,
      showZoom: true,
      showCompass: true,
    });
    nav._compass.onclick = () => {
      newMap.flyTo({
        center: [style.longitude, style.latitude],
        zoom: style.defaultZoom,
        pitch: 0,
        bearing: 0,
        speed: 4,
      });
    };
    newMap.addControl(nav, "bottom-left");

    const exportControl = new MaplibreExportControl({
      PageSize: Size.A3,
      PageOrientation: PageOrientation.Landscape,
      Crosshair: false,
      PrintableArea: true,
      Local: "fr",
      attributionOptions: { visibility: "none" },
      northIconOptions: { imageSizeFraction: 0.02 },
    });
    newMap.addControl(exportControl, "top-left");

    const scaleControl = new MaplibreGl.ScaleControl({
      maxWidth: 80,
      unit: "metric",
    });
    newMap.addControl(scaleControl, "bottom-right");

    newMap.on("error", (e) => {
      handleMapError(e.error);
    });

    newMap.on("moveend", () => {
      if (window.location.hash) hash = window.location.hash;
    });

    newMap.on("load", () => {
      setMapLoaded(true);
      if (onLoaded) onLoaded();
    });

    newMap.on("click", (e) => {
      if (
        multiSelectTool.current ||
        isEditingRef.current ||
        isRoutingRef.current
      )
        return;
      handleClick(e, newMap);
    });

    newMap.on("styleimagemissing", (e) => {
      handleMissingImage(e, newMap);
    });

    const popup = new MaplibreGl.Popup({
      closeButton: false,
      closeOnClick: false,
      offset: [0, -10],
    });
    popup.addTo(newMap);
    setPopup(popup);

    newMap.on("mousemove", (e) => {
      const feature = newMap.queryRenderedFeatures(e.point, {
        layers: newMap.getLayersOrder().filter((l) => l.startsWith("forecast")),
      })[0];
      if (!feature?.properties) return;
      popup.setLngLat(e.lngLat);
      if (feature.properties["h_max"] >= 9999)
        popup.setHTML(
          "<b>" +
            hazard?.variableName +
            "</b></br> > " +
            feature.properties["h_min"] +
            " cm"
        );
      else
        popup.setHTML(
          "<b>" +
            hazard?.variableName +
            "</b></br>" +
            (feature.properties["h_min"] >= 0
              ? feature.properties["h_min"] +
                " cm" +
                " - " +
                feature.properties["h_max"] +
                " cm"
              : feature.properties["level"] || feature.properties["alea"])
        );
    });

    newMap.on("mousemove", () => {
      if (!multiSelectTool.current) return;
    });

    mapRef.current = newMap;
    setMap(newMap);
  };
  const map = mapRef.current;

  useEffect(() => {
    if (!style || !style["version"]) return;
    if (!mapLoaded) {
      buildMap();
      return;
    }

    if (!window.location.hash) {
      if (window.history.replaceState) {
        window.history.replaceState(null, null, hash);
      } else {
        window.location.hash = hash;
      }
    }
  }, [style]);

  const queryMapFeatures = (map, point) => {
    const pointProj = map.project(point);

    const margin = 5;
    const bbox = [
      { x: pointProj.x - margin, y: pointProj.y + margin },
      { x: pointProj.x + margin, y: pointProj.y - margin },
    ];

    const allLayerIds = map.getStyle().layers.map((l) => l.id);

    const layers = layout
      .filter((l) => l.selectable && allLayerIds.includes(l.id))
      .map((l) => l.id);

    const features = map.queryRenderedFeatures(bbox, { layers });
    return features || [];
  };

  const selectStakes = (features, map) => {
    for (const f of prevSelected) {
      map?.setFeatureState(
        { source: f["source"], sourceLayer: f["sourceLayer"], id: f.id },
        { selected: false }
      );
    }
    prevSelected = [...features];
    for (const f of features) {
      map?.setFeatureState(
        { source: f["source"], sourceLayer: f["sourceLayer"], id: f.id },
        { selected: true }
      );
      const linkedStakes = linkedStakesRef.current[f.id];
      if (linkedStakes && linkedStakes.length) {
        linkedStakes.forEach(({ source, id }) => {
          map?.setFeatureState({ source, id }, { selected: true });
        });
        prevSelected.push(...linkedStakes);
      }
    }

    if (!features.length) return;
    const idx = historySelected.findIndex((f) => features[0].id === f.id);
    if (idx >= 0) historySelected.splice(idx, 1);
    historySelected.push(features[0]);
  };

  const dedupFeatures = (featuresDuped, mapExtent) => {
    const found: string[] = [];
    let features = [];
    featuresDuped.forEach((feature) => {
      if (feature.layer.id.endsWith("-sel")) return;
      if (feature.layer.id == "routeLine") {
        feature.id = "route-line-1";
      }
      const key = `${feature.source}~${feature.sourceLayer}~${feature.layer.id}~${feature.id}`;
      if (!found.includes(key)) {
        found.push(key);
        if (!feature.properties.bounding_box) {
          const geom = feature.geometry;
          if (geom) {
            const bbox = turf.bbox(geom);
            if (bbox.length !== 4) return [];
            feature.properties.bounding_box = [
              [bbox[0], bbox[1]],
              [bbox[2], bbox[3]],
            ];
          }
        } else if (typeof feature.properties.bounding_box === "string") {
          feature.properties.bounding_box = feature.properties.bounding_box
            .split(",")
            .map((c) => c.split(" ").map((a) => parseFloat(a)));
        }
        features.push(feature);
      }
    });
    features = features.sort((a, b) => {
      let pa = historySelected.findIndex((l) => l && l.id == a.id);
      let pb = historySelected.findIndex((l) => l && l.id == b.id);
      const isRouteA = a.layer.id === "routeLine";
      const isRouteB = b.layer.id === "routeLine";

      if (isRouteA && !isRouteB) return -1;
      if (!isRouteA && isRouteB) return 1;
      let ea = 100;

      if (a.properties?.bounding_box) {
        let ca = a.properties.bounding_box;
        ea = Math.max(ca[1][0] - ca[0][0], ca[1][1] - ca[0][1]);
      }

      let eb = 100;
      if (b.properties?.bounding_box) {
        let cb = b.properties.bounding_box;
        eb = Math.max(cb[1][0] - cb[0][0], cb[1][1] - cb[0][1]);
      }

      if (pa === pb) {
        pa = ea;
        pb = eb;
      }

      if (a.layer.type === "symbol") pa -= 1000;
      else if (ea > mapExtent) pa += 1000;
      if (b.layer.type === "symbol") pb -= 1000;
      else if (eb > mapExtent) pb += 1000;

      return pa - pb;
    });
    return features;
  };

  const flyMapTo = (features, map) => {
    if (features.length) {
      const coordinates = features
        .map((f) => {
          const bounds = f.properties["bounding_box"];
          if (bounds) return bounds;

          const center = f.properties["center"];
          if (center) {
            const c = center.split(" ").map((a) => parseFloat(a));
            return [c, c];
          }

          return [];
        })
        .flat();
      if (coordinates.length < 2) return;
      const bounds = coordinates.reduce((bounds, coord) => {
        if (coord[0] && coord[1]) return bounds.extend(coord);
        else return bounds;
      }, new MaplibreGl.LngLatBounds(coordinates[0], coordinates[1]));

      const pTop = window.outerHeight / 6;
      const pLeft =
        window.outerWidth > 700
          ? window.outerHeight - 300
          : window.outerWidth / 6;

      const pitch =
        60 - ((20 - Math.max(12, map.cameraForBounds(bounds).zoom)) * 60) / 8;

      map.fitBounds(bounds, {
        padding: { top: pTop, bottom: pTop, left: pLeft, right: pLeft },
        maxZoom: Math.max(17, map.getZoom()),
        pitch: pitch,
        bearing: map.getBearing(),
        duration: 850,
      });
    }
  };

  const annotateSelectedFeatures = (features) => {
    const selected = [];
    for (const f of features) {
      const props = f.properties;
      props.id = f.id;
      props.layerId = (f.layerId || f.layer?.id).toString();
      if (f.state) {
        props.dys_in = f.state.dys_in;
        if (f.state.featureResultOverrideId !== undefined) {
          props.base_dys_in = f.state.base_dys_in;
          props.featureResultOverrideId = f.state.featureResultOverrideId;
        }
      } else props.dys_in = undefined;

      props._info = f.info;
      const layer = layout.find((l) => l.id === props.layerId);
      props.layerName = layer?.name;
      if (layer)
        props._configurable =
          layer.layerType === "stake" && layer.name !== "Zones de baignade";
      props._isGeometryEditable = layer?.geomtype !== "line";

      // if (selected[srcLayer].indexOf((f2) => f2.id === f.id) <= 0)
      selected.push(props);
    }
    // for (const l in selected) selected[l].sort((a, b) => a.dys_in - b.dys_in);

    return selected;
  };

  const filterFeatures = (features) => {
    const filteredFeatures = features.filter((feature) => {
      const featureState = feature.state;
      const selectedLayer = layout.find(
        (layer) => layer.id === feature.layer.id
      );
      const selectedlayerType = selectedLayer?.layerType;
      if (feature.layer.id === "routeLine") return true;

      if (
        selectedProjectionTypeRef.current === "forecast" &&
        selectedlayerType === "stake" &&
        selectedLayer?.name !== "Zones de baignade"
      ) {
        const featureStateDysIn = featureState.dys_in;
        if (featureStateDysIn === undefined) {
          const relatedTimeInterval = timeIntervalsRef.current?.find(
            (timeInterval) => timeInterval.from === 9999
          );
          const isChecked = relatedTimeInterval?.checked;
          return isChecked;
        } else {
          const relatedTimeInterval = timeIntervalsRef.current?.find(
            (timeInterval) =>
              timeInterval.from <= featureStateDysIn &&
              timeInterval.to >= featureStateDysIn
          );
          const isChecked = relatedTimeInterval?.checked;
          return isChecked;
        }
      }
      return true;
    });
    return filteredFeatures;
  };

  const handleClick = (e, map) => {
    const point = map.unproject(e.point);
    const mapBounds = map.getBounds();
    const mapExtent = Math.min(
      mapBounds.getEast() - mapBounds.getWest(),
      mapBounds.getNorth() - mapBounds.getSouth()
    );
    const renderedFeatures = queryMapFeatures(map, point);
    const filteredFeatures = filterFeatures(renderedFeatures);
    const features = dedupFeatures(filteredFeatures, mapExtent).slice(0, 1);
    handleSelection(features, map);
  };

  const selectAddress = (address, map) => {
    const center = address.properties.center.split(" ");
    const lng = center[0];
    const lat = center[1];
    setStartCoord({ lng, lat });

    // Load only once the SVG image
    if (!svgImageRef.current) {
      const svgImage = new Image();
      svgImage.src = markerSVG;
      svgImage.height = 50;
      svgImageRef.current = svgImage;
    }
    markerRef.current = new MaplibreGl.Marker({
      element: svgImageRef.current,
      anchor: "bottom",
    })
      .setLngLat([lng, lat])
      .addTo(map);
    return;
  };

  const handleSelection = (features, map) => {
    setIsMulti(false);
    if (markerRef.current) {
      markerRef.current.remove();
    }

    if (features.length === 1 && features[0].sourceLayer === "adresses") {
      const selectedAddress = features[0];
      // handle address selection
      selectAddress(selectedAddress, map);
    } else {
      //handle stake selection
      selectStakes(features, map);
      const selectedStakes = annotateSelectedFeatures(features);
      setSelectedStakes(selectedStakes);
      setSelectedStakesFiltered(selectedStakes);
      pushHistory(selectedStakes);
    }

    flyMapTo(features, map);
  };

  const handleMapError = (error) => {
    const errString = JSON.stringify(error);
    if (errString === prevErr) return;
    console.error(error);
    console.log(style);
    setPrevErr(errString);
  };

  const handleMissingImage = MapImageHandler;

  const handleChangeMultiSelectionToolActivation = () => {
    setIsMultiSelectionToolActivated(!isMultiSelectionToolActivated);
    toggleMultiSelectTool();
  };

  const toggleMultiSelectTool = () => {
    const map = mapRef.current;

    // If drawing is already active, cancel it
    if (multiSelectTool.current) {
      multiSelectTool.current.clear();
      multiSelectTool.current.setMode("static");
      multiSelectTool.current.stop();
      multiSelectTool.current = undefined;

      // Optionally reset UI state
      setIsMulti(false);
      setSelectedStakes([]);
      setSelectedStakesFiltered([]);
      return;
    }
    const draw = new TerraDraw({
      adapter: new TerraDrawMapLibreGLAdapter({
        map: map,
        lib: MaplibreGl,
      }),
      modes: [
        new TerraDrawRenderMode({ styles: {}, modeName: "render" }),
        new TerraDrawFreehandMode({
          validation: (feature, { updateType }) => {
            if (updateType === "finish" || updateType === "commit") {
              if (!ValidateNotSelfIntersecting(feature).valid) {
                draw.clear();
                draw.setMode("static");
                multiSelectTool.current.stop();
                setTimeout(() => (multiSelectTool.current = undefined));
                return { valid: false };
              }
            }
            return { valid: true };
          },
        }),
      ],
    });

    draw.on("finish", (id, context) => {
      if (context.action === "draw") {
        const polygon = turf.polygon(
          draw.getSnapshot()[0].geometry.coordinates
        );
        const polygonBoundingBox = turf.bbox(polygon);

        const southWest = [polygonBoundingBox[0], polygonBoundingBox[1]];
        const northEast = [polygonBoundingBox[2], polygonBoundingBox[3]];

        const northEastPointPixel = map?.project(northEast);
        const southWestPointPixel = map?.project(southWest);
        const layers = layout
          .filter((l) => l.selectable && l.layerType === "stake")
          .map((l) => l.id);
        const features = map?.queryRenderedFeatures(
          [southWestPointPixel, northEastPointPixel],
          { layers: layers }
        );

        const filter = features?.filter((feature) => {
          let geom = undefined;
          const coords = feature.geometry.coordinates;
          if (coords.length > 1 && coords.every((a) => a.length === 1))
            for (const i in coords) coords[i] = coords[i][0];
          switch (feature.geometry.type) {
            case "Polygon":
              geom = turf.polygon(coords);
              break;
            case "MultiPolygon":
              geom = turf.multiPolygon(coords);
              break;
            default:
              geom = turf.lineString(coords[0]);
          }
          return !(undefined === turf.intersect(geom, polygon));
        });
        selectStakes(filter, map);
        const selected = annotateSelectedFeatures(dedupFeatures(features));

        setSelectedStakes(selected);
        setSelectedStakesFiltered(selected);
        setIsMulti(true);
        pushHistory(selected);

        draw.clear();
        draw.setMode("static");
        multiSelectTool.current.stop();
        setIsMultiSelectionToolActivated(false);
        setTimeout(() => (multiSelectTool.current = undefined));
      }
    });
    draw.start();
    draw.setMode("freehand");
    multiSelectTool.current = draw;
  };

  const pushHistory = (selected) => {
    const rawLastSearch = localStorage.getItem(style?.id + "-lastSearched");
    const lastSearch = rawLastSearch ? JSON.parse(rawLastSearch) : [];
    if (
      !selected ||
      !Object.keys(selected) ||
      !selected[Object.keys(selected)[0]]
    )
      return;
    const item = selected[0];
    const exIndex = lastSearch.findIndex(
      (e) => e.id === item.id && e.layerId === item.layerId
    );
    if (exIndex >= 0) lastSearch.splice(exIndex, 1);
    lastSearch.push(item);
    if (lastSearch.length > 30) lastSearch.splice(0, 1);
    localStorage.setItem(
      style?.id + "-lastSearched",
      JSON.stringify(lastSearch)
    );
  };

  useEffect(() => {
    const map = mapRef.current;
    if (!style || !map || hoveredStakes.length === 0) {
      return;
    }
    const allHoveredStakes: any[] = [];
    hoveredStakes.forEach((hoveredStake) => {
      const layer = style?.layers.find(
        (l) => l.id === hoveredStake.layerId.toString()
      );
      if (!layer) {
        return;
      }
      if (hoveredStake.id) {
        allHoveredStakes.push({
          source: layer.source,
          sourceLayer: layer["source-layer"],
          id: hoveredStake.id,
        });
        const linkedStakes = linkedStakesRef.current[hoveredStake.id];
        if (linkedStakes) {
          linkedStakes.forEach((linkedStake) => {
            allHoveredStakes.push(linkedStake);
          });
        }
      } else if (hoveredStake.layerId) {
        const features = map.querySourceFeatures(layer.source, {
          sourceLayer: layer["source-layer"],
          filter: hoveredStake.filter,
        });
        features.forEach((feature) => {
          allHoveredStakes.push({
            source: layer.source,
            sourceLayer: layer["source-layer"],
            id: feature.id,
          });
          const linkedStakes = linkedStakesRef.current[feature.id];
          if (linkedStakes) {
            linkedStakes.forEach((linkedStake) => {
              allHoveredStakes.push(linkedStake);
            });
          }
        });
      }
      allHoveredStakes.forEach(({ source, sourceLayer, id }) => {
        map.setFeatureState(
          {
            source,
            sourceLayer,
            id,
          },
          { hover: true }
        );
      });
    });

    return () => {
      allHoveredStakes.forEach(({ source, sourceLayer, id }) => {
        map.setFeatureState(
          {
            source,
            sourceLayer,
            id,
          },
          { hover: false }
        );
      });
    };
  }, [hoveredStakes, mapRef.current]);

  return (
    <>
      <div id="map" ref={(el) => (container = el)} tabIndex={0}></div>
      <MapTools
        style={style}
        layout={layout}
        applyLayout={applyLayout}
        isMultiSelectionToolActivated={isMultiSelectionToolActivated}
        handleChangeMultiSelectionToolActivation={
          handleChangeMultiSelectionToolActivation
        }
      />
      <MapStakeGeometryEditor
        stakeGeometry={stakeGeometry}
        mapRef={mapRef}
        mapLoaded={mapLoaded}
        isEditingRef={isEditingRef}
      />
      <MapRoutingDrawer
        mapRef={mapRef}
        isRoutingRef={isRoutingRef}
        startCoord={startCoord}
        layout={layout}
        vehicleId={vehicleId}
      ></MapRoutingDrawer>
      <MapResourcesDisplay
        mapRef={mapRef}
        popupRef={popupRef}
        ressources={ressources}
        placemarks={placemarks}
        setPlacemarks={setPlacemarks}
        imageMarkers={imageMarkers}
        setImageMarkers={setImageMarkers}
        mapMarkerAbstraction={mapMarkerAbstraction}
        vehicles={vehicles}
        setVehicles={setVehicles}
        setVehicleId={setVehicleId}
        shelters={shelters}
        setshelters={setshelters}
        assets={assets}
        setAssets={setAssets}
        organisationId={organisationId}
        photosByPlacemark={photos}
        setPhotosByPlacemark={setPhotos}
      />
    </>
  );
};

export default Map;
