import React, { useEffect, useState, useRef } from "react";
import MapInfoBanner from "./MapInfoBanner";
import { useMapStore, useProjectionStore } from "../../store";
import MaplibreGl from "maplibre-gl";
import markerSVG from "../marker.svg";
import { ValidateButton } from "../Button";
import { createRoot } from "react-dom/client";
import { MapLayerAbstraction } from "../../types";
import useCurrentUser from "../Users/CurrentUser";
import { Toast } from "../Toast";

type Props = {
  mapRef: React.MutableRefObject<MaplibreGl.Map | null>;
  isRoutingRef: React.MutableRefObject<boolean>;
  startCoord: { lat: number; lng: number } | null;
  layout: MapLayerAbstraction[];
  vehicleId: string | null;
};
export const MapRoutingDrawer = ({
  mapRef,
  isRoutingRef,
  startCoord,
  layout,
  vehicleId,
}: Props) => {
  const mapMode = useMapStore((state) => state.mapMode);
  const setMapMode = useMapStore((state) => state.setMapMode);
  const posMarker = useMapStore((state) => state.posMarker);
  const destMarkerRef = useRef<MaplibreGl.Marker>();
  const selectedProjection = useProjectionStore(
    (state) => state.selectedProjection
  );
  const currentUser = useCurrentUser();
  const organisationId = localStorage.getItem("currentOrg");
  let bulletinId: number | null = null;
  let scenarioIds: number[] | null = null;

  if (selectedProjection?.type === "forecast") {
    bulletinId = selectedProjection.id ?? null;
    scenarioIds = null;
  } else if (selectedProjection?.type === "multi-scenario") {
    scenarioIds = selectedProjection.scenarios?.map((s) => s.id) ?? null;
    bulletinId = null;
  } else {
    scenarioIds = selectedProjection?.id ? [selectedProjection.id] : null;
    bulletinId = null;
  }

  const [start, setStart] = useState<{
    lat: number;
    lng: number;
  } | null>(null);

  const [routingStep, setRoutingStep] = useState<
    "destination" | "route" | "done"
  >("destination");
  useEffect(() => {
    setStart(startCoord);
  }, [startCoord]);
  useEffect(() => {
    const map = mapRef.current;
    if (!map) return;

    const onRouteClick = (e) => {
      if (!map.getLayer("routeLine")) return;

      const features = map.queryRenderedFeatures(e.point, {
        layers: ["routeLine"],
      });

      if (!features.length) return;
      const coordinates = e.lngLat;
      const popupNode = document.createElement("div");

      const popup = new MaplibreGl.Popup({ closeOnClick: true })
        .setLngLat(coordinates)
        .setDOMContent(popupNode)
        .addTo(map);

      const root = createRoot(popupNode);

      const handleDeleteRoute = () => {
        if (map.getSource("route")) {
          if (map.getLayer("routeLine")) {
            map.removeLayer("routeLine");
          }
          map.removeSource("route");
        }

        popup.remove();
        setStart(null);
        setRoutingStep("destination");
      };

      root.render(
        <div
          style={{
            padding: "8px 8px",
          }}
        >
          <ValidateButton
            icon={<i className="fas fa-trash" />}
            text="Supprimer"
            onValidate={handleDeleteRoute}
            disabled={false}
          />
        </div>
      );
    };

    map.on("click", onRouteClick);

    return () => {
      map.off("click", onRouteClick);
    };
  }, [mapRef.current]);

  useEffect(() => {
    const map = mapRef.current;
    if (!map) return;

    const OriginalPopup = MaplibreGl.Popup;
    if (mapMode === "routing") {
      isRoutingRef.current = true;

      class SilentPopup extends OriginalPopup {
        addTo() {
          return this;
        }
      }
      MaplibreGl.Popup = SilentPopup as any;
    } else {
      MaplibreGl.Popup = OriginalPopup;
    }

    return () => {
      MaplibreGl.Popup = OriginalPopup;
    };
  }, [mapRef.current, mapMode]);

  useEffect(() => {
    const map = mapRef.current;
    if (!map) return;

    if (mapMode === "routing") {
      const popups = document.querySelectorAll(".maplibregl-popup");
      popups.forEach((popup) => popup.remove());
    }
  }, [mapMode, mapRef.current]);

  useEffect(() => {
    const map = mapRef.current;
    if (!map) return;

    const handleContextMenu = (e) => {
      if (mapMode !== "routing" || routingStep !== "destination") return;

      e.originalEvent.preventDefault();
      e.originalEvent.stopPropagation();

      const { lng, lat } = e.lngLat;

      if (destMarkerRef.current) destMarkerRef.current.remove();
      const svgImage = new Image();
      svgImage.src = markerSVG;
      svgImage.height = 50;

      const marker = new MaplibreGl.Marker({ element: svgImage })
        .setLngLat([lng, lat])
        .addTo(map);
      destMarkerRef.current = marker;
      setStart({ lat, lng });
    };

    map.on("click", handleContextMenu);

    return () => {
      map.off("click", handleContextMenu);
    };
  }, [mapRef.current, mapMode, routingStep]);

  const handleShowRoute = () => {
    const map = mapRef.current;
    if (!map) return;
    if (!start || !posMarker) return Promise.reject();

    return getRouteToLocation(
      posMarker.lat,
      posMarker.lng,
      start.lat,
      start.lng,
      map,
      layout,
      scenarioIds,
      bulletinId,
      vehicleId,
      currentUser?.hasRole("keyros") && organisationId
    );
  };

  const handleCancel = () => {
    const map = mapRef.current;
    if (!map) return;
    if (destMarkerRef.current) {
      destMarkerRef.current.remove();
    }

    if (map.getLayer("routeLine")) {
      map.removeLayer("routeLine");
    }
    if (map.getSource("route")) {
      map.removeSource("route");
    }

    setStart(null);
    isRoutingRef.current = false;
    setRoutingStep("destination");
    setMapMode("default");
    if (destMarkerRef.current) destMarkerRef.current.remove();
  };

  const handleValidate = async () => {
    if (routingStep === "destination") {
      if (!start) {
        Toast.error({
          title: "Point de départ requis",
          body: "Veuillez sélectionner un point de départ avant de valider.",
        });
        return;
      }

      setRoutingStep("route");

      try {
        await handleShowRoute();
        setRoutingStep("done");
      } catch (e: any) {
        console.error(e);
        Toast.error({
          title:
            "Erreur de routage, aucun itinéraire trouvé. Veuillez sélectionner un autre point de départ.",
          body:
            e.message ||
            "Aucun itinéraire trouvé. Veuillez sélectionner un autre point de départ.",
        });
        setRoutingStep("destination");
      }
    } else if (routingStep === "done") {
      setRoutingStep("destination");
      setMapMode("default");
      isRoutingRef.current = false;
      if (destMarkerRef.current) destMarkerRef.current.remove();
    }
  };

  if (mapMode === "routing") {
    return (
      <MapInfoBanner
        text={
          routingStep === "destination"
            ? "Cliquez sur la carte ou recherchez votre position"
            : routingStep === "route"
            ? "Itinéraire en cours de tracé..."
            : "Itinéraire tracé."
        }
        handleCancel={handleCancel}
        handleValidate={handleValidate}
        isPending={routingStep === "route"}
        isFinal={routingStep === "done"}
      />
    );
  }

  return null;
};

export const getRouteToLocation = (
  lat: number,
  lng: number,
  startLat: number,
  startLon: number,
  map: MaplibreGl.Map,
  layout: MapLayerAbstraction[],
  scenarioIds: number[] | null,
  bulletinId: number | null,
  vehicleId: string | null,
  organisationId: string | undefined
): Promise<void> => {
  const baseUrl = `/vehicles/${vehicleId}/destination`;
  const params = new URLSearchParams({
    start_lon: startLon.toString(),
    start_lat: startLat.toString(),
    end_lon: lng.toString(),
    end_lat: lat.toString(),
  });

  if (scenarioIds?.length) {
    scenarioIds?.forEach((id) => {
      if (id !== undefined && id !== null) {
        params.append("scenario_ids", id.toString());
      }
    });
  } else if (bulletinId) {
    params.append("bulletin_id", bulletinId.toString());
  }

  if (organisationId) {
    params.append("oid", organisationId);
  }

  const routeUrl = `${baseUrl}?${params.toString()}`;
  return fetch(routeUrl)
    .then((res) => res.json())
    .then((feature) => {
      if (!feature?.geometry?.coordinates?.length) {
        return Promise.reject(new Error("No route found"));
      }

      if (map.getSource("route")) {
        map.removeLayer("routeLine");
        map.removeSource("route");
      }

      map.addSource("route", {
        type: "geojson",
        data: feature,
      });

      const routeLayer = {
        id: "routeLine",
        type: "line",
        source: "route",
        layout: {
          "line-join": "round",
          "line-cap": "round",
        },
        paint: {
          "line-color": "#3b82f6",
          "line-width": 5,
        },
      };
      map.addLayer(routeLayer);

      layout.push({
        id: routeLayer.id,
        name: "Route Line",
        type: "line",
        layerType: "routingLine",
        selectable: true,
        publicNames: [],
        uuid: "route-line-layer",
        paint: routeLayer.paint,
        source: "route",
        icon: "",
        layout: routeLayer.layout,
        attributions: null,
      });

      map.flyTo({ center: [lng, lat], zoom: 15 });

      return;
    });
};
