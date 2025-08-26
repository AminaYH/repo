import MaplibreGl from "maplibre-gl";
import { Placemark } from "../types/Placemark";
export const COORDINATE_THRESHOLD = 0.0001;

export function enlargeMarker(el: HTMLElement, zoom: number) {
  const size = getZoomSize(zoom) * 1.2;

  el.style.width = `${size}px`;
  el.style.height = `${size}px`;
  el.style.zIndex = "9";
}

export function resetMarkerSize(el: HTMLElement, zoom: number) {
  const size = getZoomSize(zoom);

  el.style.width = `${size}px`;
  el.style.height = `${size}px`;
  el.style.zIndex = "0";
}

const minSize = 20;
const maxSize = 55;
export const getZoomSize = (zoom: number) => {
  return (
    minSize + (maxSize - minSize) * Math.min(1, Math.max(0, (zoom - 10) / 6))
  );
};

export const getPopupOffset = (zoom: number) => {
  const size = getZoomSize(zoom) * 1.2;
  const topOffset = size / 3;
  const midOffset = (topOffset + size) / 2;
  return {
    top: [0, -topOffset],
    "top-left": [0, -topOffset],
    "top-right": [0, -topOffset],
    bottom: [0, -size],
    "bottom-left": [0, -size],
    "bottom-right": [0, -size],
    right: [-size / 3, -midOffset],
    left: [size / 3, -midOffset],
  };
};

export function createMarkerElement(markerImage: string, map: MaplibreGl.Map) {
  const el = document.createElement("img");
  el.src = markerImage;
  const size = getZoomSize(map.getZoom());

  el.style.width = `${size}px`;
  el.style.height = `${size}px`;
  el.style.cursor = "pointer";
  el.addEventListener("mouseenter", () => {
    map.getCanvas().style.cursor = "pointer";
  });
  el.addEventListener("mouseleave", () => {
    map.getCanvas().style.cursor = "";
  });
  return el;
}

export function addMarkerWithPhoto(
  lngLat: MaplibreGl.LngLatLike,
  map: MaplibreGl.Map,
  popup: MaplibreGl.Popup,
  markerImage: string,
  setMarkers: React.Dispatch<React.SetStateAction<MaplibreGl.Marker[]>>,
  markers: MaplibreGl.Marker[]
) {
  const el = createMarkerElement(markerImage, map);
  const marker = new MaplibreGl.Marker({ element: el })
    .setLngLat(lngLat)
    .addTo(map);
  markers.push(marker);
  setMarkers((prev) => [...prev, marker]);
  el.addEventListener("click", (e) => {
    e.stopPropagation();
    marker.setPopup(popup).togglePopup();
  });

  map.on("zoom", () => {
    const size = getZoomSize(map.getZoom());

    // Update all markers
    markers.forEach((marker) => {
      const element = marker.getElement();
      element.style.width = `${size}px`;
      element.style.height = `${size}px`;
    });
  });
}

export const isSamePlacemark = (
  pmLatitude: number,
  pmLongitude: number,
  lat: number,
  lng: number,
  threshold = COORDINATE_THRESHOLD
): boolean => {
  return (
    Math.abs(pmLatitude - lat) < threshold &&
    threshold > Math.abs(pmLongitude - lng)
  );
};

export function getPhotoDataFromPlacemarks(
  placemarks: Placemark[]
): { url: string; createdAt: string }[] {
  return placemarks.flatMap((pm) =>
    pm.documents.map((doc) => {
      return {
        url: doc.url,
        createdAt: doc.createdAt,
      };
    })
  );
}
