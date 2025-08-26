import React, { useEffect, useRef } from "react";
import MaplibreGl, { Popup } from "maplibre-gl";
import {
  assetMarker,
  carMarker,
  shelterMarker as refugeMarker,
  photoMarker,
} from "../../../assets/images/icons";

import { addViewToPopUp } from "./PopupContent";
import { createRoot } from "react-dom/client";
import {
  VehicleComponent,
  AssetComponent,
  RefugeComponent,
} from "./PopupContent";
import { createConsumer } from "@rails/actioncable";
import { Resources } from "../../types";
import { MapMarkerType, Placemark, PhotosByPlacemark } from "../../types";
import {
  enlargeMarker,
  resetMarkerSize,
  createMarkerElement,
  getZoomSize,
  getPopupOffset,
} from "../../utils/index";

export interface MappableItem {
  id: number;
  latitude: number;
  longitude: number;
}

async function displayMarkers(
  response: Resources | undefined,
  marker: MapMarkerType,
  mapRef: React.MutableRefObject<MaplibreGl.Map | null>,
  popupRef: React.MutableRefObject<maplibregl.Popup | null>,
  lastEnlargedMarkerElRef: React.MutableRefObject<HTMLElement | null>,
  onSelectVehicle?: (id: string) => void
): Promise<MaplibreGl.Marker[]> {
  const map = mapRef.current;
  if (!map || !response) {
    return [];
  }
  let data;
  let markerImage: string;
  switch (marker) {
    case "vehicles":
      markerImage = carMarker;
      data = response.vehicles;
      break;
    case "shelters":
      markerImage = refugeMarker;
      data = response.shelters;
      break;
    case "assets":
      markerImage = assetMarker;
      data = response.assets;
      break;
    default:
      markerImage = photoMarker;
      data = [];
  }
  const bounds = map.getBounds();
  const createdMarkers: MaplibreGl.Marker[] = [];
  for (const placemark of data) {
    const lngLat: [number, number] = [
      placemark.location.lng,
      placemark.location.lat,
    ];
    // if (!bounds.contains(lngLat)) continue;
    const el = createMarkerElement(markerImage, map);
    el.dataset.id = String(placemark.id);

    const popup = new MaplibreGl.Popup({
      offset: getPopupOffset(map.getZoom()),
      maxWidth: "300px",
      className: "maplibregl-popup custom-popup",
      closeButton: false,
      closeOnClick: false,
    });
    const container = document.createElement("div");
    const root = createRoot(container);
    container.dataset.id = placemark.id;
    if (marker === "vehicles") {
      root.render(
        <VehicleComponent
          data={placemark}
          map={map}
          onSelectVehicle={() => onSelectVehicle?.(String(placemark.id))}
        />
      );
    } else if (marker === "shelters") {
      root.render(<RefugeComponent data={placemark} map={map} />);
    } else if (marker === "assets") {
      root.render(<AssetComponent data={placemark} map={map} />);
    }
    popup.setDOMContent(container);
    popup.on("open", (caller) => {
      caller.target.setOffset(getPopupOffset(map.getZoom()));
    });
    popup.on("close", () => {
      if (lastEnlargedMarkerElRef.current) {
        resetMarkerSize(lastEnlargedMarkerElRef.current, map.getZoom());
        lastEnlargedMarkerElRef.current = null;
      }
    });
    const markerObj = new MaplibreGl.Marker({
      element: el,
      anchor: "bottom",
      scale: 5,
    })
      .setLngLat(lngLat)
      .setPopup(popup)
      .addTo(map);

    createdMarkers.push(markerObj);
  }
  createdMarkers.forEach((markerObj) => {
    const el = markerObj.getElement();

    el.addEventListener("click", (e) => {
      e.stopPropagation();

      if (
        lastEnlargedMarkerElRef.current &&
        lastEnlargedMarkerElRef.current !== el
      ) {
        resetMarkerSize(lastEnlargedMarkerElRef.current, map.getZoom());
        popupRef.current?.remove();
        popupRef.current = null;
      }

      if (lastEnlargedMarkerElRef.current === el && popupRef.current) {
        popupRef.current.remove();
        popupRef.current = null;
        resetMarkerSize(el, map.getZoom());
        lastEnlargedMarkerElRef.current = null;
        return;
      }

      enlargeMarker(el, map.getZoom());
      markerObj.togglePopup();
      popupRef.current = markerObj.getPopup();
      lastEnlargedMarkerElRef.current = el;
    });
  });

  map.on("click", () => {
    if (popupRef.current) {
      popupRef.current.remove();
      popupRef.current = null;
    }
    if (lastEnlargedMarkerElRef.current) {
      resetMarkerSize(lastEnlargedMarkerElRef.current, map.getZoom());
      lastEnlargedMarkerElRef.current = null;
    }
  });

  map.on("zoom", () => {
    const zoom = map.getZoom();
    const size = getZoomSize(zoom);

    // Update all markers
    createdMarkers.forEach((marker) => {
      const element = marker.getElement();
      element.style.width = `${size}px`;
      element.style.height = `${size}px`;
    });

    if (popupRef.current) popupRef.current.setOffset(getPopupOffset(zoom));
  });

  return createdMarkers;
}

interface HandleImageMarkersProps {
  mapRef: React.MutableRefObject<maplibregl.Map | null>;
  popupRef: React.MutableRefObject<maplibregl.Popup | null>;
  imageMarkers: maplibregl.Marker[];
  placemarks: Placemark[];
  setPlacemarks: React.Dispatch<React.SetStateAction<Placemark[]>>;
  setImageMarkers: React.Dispatch<React.SetStateAction<maplibregl.Marker[]>>;
  mapMarkerAbstraction: Record<MapMarkerType, boolean>;
  photosByPlacemark: PhotosByPlacemark;
  setPhotosByPlacemark: React.Dispatch<React.SetStateAction<PhotosByPlacemark>>;
  organisationId: string | undefined;
  lastEnlargedMarkerElRef: React.MutableRefObject<HTMLElement | null>;
}
function handleImageMarkers({
  mapRef,
  popupRef,
  imageMarkers,
  placemarks,
  setPlacemarks,
  setImageMarkers,
  mapMarkerAbstraction,
  photosByPlacemark,
  setPhotosByPlacemark,
  organisationId,
  lastEnlargedMarkerElRef,
}: HandleImageMarkersProps) {
  const map = mapRef.current;
  if (!map) return;
  popupRef.current?.remove();
  popupRef.current = null;

  const bounds = map.getBounds();

  placemarks.forEach((placemark) => {
    const lngLat: [number, number] = [placemark.longitude, placemark.latitude];
    if (!bounds.contains(lngLat)) return;

    const el = createMarkerElement(photoMarker, map);
    const marker = new MaplibreGl.Marker({ element: el, scale: 5 })
      .setLngLat(lngLat)
      .addTo(map);
    const popup = new Popup({
      offset: getPopupOffset(map.getZoom()),
      maxWidth: "300px",
      className: "maplibregl-popup custom-popup",
      closeButton: false,
      closeOnClick: false,
    });
    const container = document.createElement("div");
    const root = createRoot(container);
    const openPopup = () => {
      addViewToPopUp(
        placemarks,
        setPlacemarks,
        imageMarkers,
        setImageMarkers,
        placemark.latitude,
        placemark.longitude,
        photosByPlacemark,
        setPhotosByPlacemark,
        root,
        map,
        popup,
        organisationId
      );
      popup.setDOMContent(container);
      marker.setPopup(popup).togglePopup();
      popupRef.current = popup;
      enlargeMarker(el, map.getZoom());
      lastEnlargedMarkerElRef.current = el;
    };

    el.addEventListener("click", (e) => {
      e.stopPropagation();
      const isSame = popupRef.current === popup;
      popupRef.current?.remove();
      popupRef.current = null;
      if (lastEnlargedMarkerElRef.current) {
        resetMarkerSize(lastEnlargedMarkerElRef.current, map.getZoom());
        lastEnlargedMarkerElRef.current = null;
      }
      if (!isSame) openPopup();
    });

    popup.on("close", () => {
      if (lastEnlargedMarkerElRef.current) {
        resetMarkerSize(lastEnlargedMarkerElRef.current, map.getZoom());
        lastEnlargedMarkerElRef.current = null;
      }
    });

    imageMarkers.push(marker);
  });

  imageMarkers.forEach((marker) => {
    const el = marker.getElement();
    el.style.display = mapMarkerAbstraction.placemark ? "block" : "none";
  });
}
interface HandleContextMenuProps {
  event: maplibregl.MapMouseEvent;
  imageMarkers: maplibregl.Marker[];
  setImageMarkers: React.Dispatch<React.SetStateAction<maplibregl.Marker[]>>;
  popupRef: React.MutableRefObject<Popup | null>;
  placemarks: Placemark[];
  setPlacemarks: React.Dispatch<React.SetStateAction<Placemark[]>>;
  photosByPlacemark: PhotosByPlacemark;
  setPhotosByPlacemark: React.Dispatch<React.SetStateAction<PhotosByPlacemark>>;
  map: MaplibreGl.Map;
  organisationId: string | undefined;
  lastEnlargedMarkerElRef: React.MutableRefObject<HTMLElement | null>;
}
function handleContextMenu({
  event,
  imageMarkers,
  setImageMarkers,
  popupRef,
  placemarks,
  setPlacemarks,
  photosByPlacemark,
  setPhotosByPlacemark,
  map,
  organisationId,
  lastEnlargedMarkerElRef,
}: HandleContextMenuProps) {
  popupRef.current?.remove();
  if (lastEnlargedMarkerElRef.current) {
    resetMarkerSize(lastEnlargedMarkerElRef.current, map.getZoom());
    lastEnlargedMarkerElRef.current = null;
  }
  popupRef.current = null;

  const { lngLat } = event;
  const el = document.createElement("div");
  el.className = "marker";

  const marker = new MaplibreGl.Marker({ element: el, anchor: "bottom" })
    .setLngLat(lngLat)
    .addTo(map);

  setImageMarkers((prev) => [...prev, marker]);
  const popup = new MaplibreGl.Popup({
    offset: 0,
    className: "custom-popup",
    closeButton: false,
    closeOnClick: false,
  });
  const container = document.createElement("div");
  const root = createRoot(container);
  const openPopup = () => {
    addViewToPopUp(
      placemarks,
      setPlacemarks,
      imageMarkers,
      setImageMarkers,
      lngLat.lat,
      lngLat.lng,
      photosByPlacemark,
      setPhotosByPlacemark,
      root,
      map,
      popup,
      organisationId
    );
    popup.setLngLat(lngLat).setDOMContent(container).addTo(map);
    popupRef.current = popup;
    enlargeMarker(el, map.getZoom());
    lastEnlargedMarkerElRef.current = el;
  };

  el.addEventListener("click", (e) => {
    e.stopPropagation();
    const isSame = popupRef.current === popup;
    popupRef.current?.remove();
    popupRef.current = null;
    if (lastEnlargedMarkerElRef.current) {
      resetMarkerSize(lastEnlargedMarkerElRef.current, map.getZoom());
      lastEnlargedMarkerElRef.current = null;
    }
    if (!isSame) openPopup();
  });
  map.on("click", () => {
    popupRef.current?.remove();
    popupRef.current = null;
    if (lastEnlargedMarkerElRef.current) {
      resetMarkerSize(lastEnlargedMarkerElRef.current, map.getZoom());
      lastEnlargedMarkerElRef.current = null;
    }
  });
  popup.on("close", () => {
    if (lastEnlargedMarkerElRef.current) {
      resetMarkerSize(lastEnlargedMarkerElRef.current, map.getZoom());
      lastEnlargedMarkerElRef.current = null;
    }
  });

  openPopup();
}
interface MapResourcesDisplayProps {
  mapRef: React.MutableRefObject<MaplibreGl.Map | null>;
  popupRef: React.MutableRefObject<MaplibreGl.Popup | null>;
  ressources: Resources | undefined;
  placemarks: Placemark[];
  setPlacemarks: React.Dispatch<React.SetStateAction<Placemark[]>>;
  imageMarkers: MaplibreGl.Marker[];
  setImageMarkers: React.Dispatch<React.SetStateAction<MaplibreGl.Marker[]>>;
  mapMarkerAbstraction: Record<MapMarkerType, boolean>;
  vehicles: MaplibreGl.Marker[];
  setVehicles: React.Dispatch<React.SetStateAction<MaplibreGl.Marker[]>>;
  setVehicleId: (id: string) => void;
  shelters: MaplibreGl.Marker[];
  setshelters: React.Dispatch<React.SetStateAction<MaplibreGl.Marker[]>>;
  assets: MaplibreGl.Marker[];
  setAssets: React.Dispatch<React.SetStateAction<MaplibreGl.Marker[]>>;
  organisationId: string | undefined;
  photosByPlacemark: PhotosByPlacemark;
  setPhotosByPlacemark: React.Dispatch<React.SetStateAction<PhotosByPlacemark>>;
}

const MapResourcesDisplay = ({
  mapRef,
  popupRef,
  ressources,
  placemarks,
  setPlacemarks,
  imageMarkers,
  setImageMarkers,
  mapMarkerAbstraction,
  vehicles,
  setVehicles,
  setVehicleId,
  shelters,
  setshelters,
  assets,
  setAssets,
  organisationId,
  photosByPlacemark,
  setPhotosByPlacemark,
}: MapResourcesDisplayProps) => {
  const map = mapRef.current;
  const lastEnlargedMarkerElRef = useRef<HTMLElement | null>(null);

  useEffect(() => {
    if (!map) return;

    if (ressources) {
      setPlacemarks(ressources.images);
      handleImageMarkers({
        mapRef,
        popupRef,
        imageMarkers,
        placemarks,
        setPlacemarks,
        setImageMarkers,
        mapMarkerAbstraction,
        photosByPlacemark,
        setPhotosByPlacemark,
        organisationId,
        lastEnlargedMarkerElRef,
      });
    } else {
      imageMarkers.forEach((marker) => marker.remove());
      setImageMarkers([]);
    }
  }, [
    mapMarkerAbstraction.placemark,
    ressources,
    mapRef,
    popupRef,
    placemarks,
    setPhotosByPlacemark,
    photosByPlacemark,
  ]);
  useEffect(() => {
    if (!map) return;

    const onContextMenu = (event) => {
      handleContextMenu({
        event,
        imageMarkers,
        setImageMarkers,
        popupRef,
        placemarks,
        setPlacemarks,
        photosByPlacemark,
        setPhotosByPlacemark,
        map,
        organisationId,
        lastEnlargedMarkerElRef,
      });
    };
    map.on("contextmenu", onContextMenu);
    return () => {
      map.off("contextmenu", onContextMenu);
    };
  }, [mapMarkerAbstraction.placemark, popupRef, imageMarkers, placemarks]);
  // Vehicles
  useEffect(() => {
    if (!map) return;
    async function updateVehicles() {
      vehicles.forEach((marker) => marker.remove());
      setVehicles([]);
      if (ressources && mapMarkerAbstraction.vehicles) {
        const newMarkers = await displayMarkers(
          ressources,
          "vehicles",
          mapRef,
          popupRef,
          lastEnlargedMarkerElRef,
          setVehicleId
        );
        setVehicles(newMarkers);
      }
    }
    updateVehicles();
  }, [
    mapMarkerAbstraction.vehicles,
    ressources,
    mapRef,
    organisationId,
    lastEnlargedMarkerElRef,
  ]);
  // Shelters
  useEffect(() => {
    if (!map) return;
    async function updateShelters() {
      shelters.forEach((marker) => marker.remove());
      setshelters([]);
      if (ressources && mapMarkerAbstraction.shelters) {
        const newMarkers = await displayMarkers(
          ressources,
          "shelters",
          mapRef,
          popupRef,
          lastEnlargedMarkerElRef
        );
        setshelters(newMarkers);
      }
    }
    updateShelters();
  }, [mapMarkerAbstraction.shelters, mapRef, ressources, organisationId]);
  // Assets
  useEffect(() => {
    if (!map) return;
    async function updateAssets() {
      assets.forEach((marker) => marker.remove());
      setAssets([]);
      if (ressources && mapMarkerAbstraction.assets) {
        const newMarkers = await displayMarkers(
          ressources,
          "assets",
          mapRef,
          popupRef,
          lastEnlargedMarkerElRef
        );
        setAssets(newMarkers);
      }
    }
    updateAssets();
  }, [mapMarkerAbstraction.assets, mapRef, ressources, organisationId]);
  return null;
};
export function useVehicleWebSocket(setVehicles) {
  const lastCoordMap = useRef({});
  useEffect(() => {
    const consumer = createConsumer("/cable");
    consumer.subscriptions.create(
      { channel: "VehicleChannel" },
      {
        received: (data) => {
          const vehicleId = String(data.vehicle_id);
          const newCoord = data.coordinates?.[0];
          if (!newCoord) return;

          const lastCoord = lastCoordMap.current[vehicleId];
          if (
            lastCoord &&
            lastCoord[0] === newCoord[0] &&
            lastCoord[1] === newCoord[1]
          ) {
            return;
          }
          lastCoordMap.current[vehicleId] = newCoord;
          setVehicles((prevMarkers) => {
            prevMarkers.forEach((marker) => {
              const el = marker.getElement();
              if (el?.dataset.id === vehicleId) {
                marker.setLngLat(newCoord);
                enlargeMarker(el, map.getZoom());
              }
            });
            return prevMarkers;
          });
        },

        connected() {},

        disconnected() {},
      }
    );
    return () => {
      consumer.disconnect();
    };
  }, [setVehicles]);
}

export default MapResourcesDisplay;
