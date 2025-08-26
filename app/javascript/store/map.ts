import { create } from "zustand";
import type { Map } from "maplibre-gl";

import type { MapMode } from "../types";

interface MapStore {
  map: Map | undefined;
  setMap: (mapInstance: Map) => void;
  mapMode: MapMode;
  setMapMode: (mapMode: MapMode) => void;
  posMarker?: { lat: number; lng: number };
  setPosMarker: (pos: { lat: number; lng: number } | undefined) => void;
  reloadVectorTileSourceFromLayer: (layerId: number | undefined) => void;
}

// to-do: choose between {}, [], or undefined as default value
export const useMapStore = create<MapStore>((set, get) => ({
  map: undefined,
  setMap: (mapInstance) => set({ map: mapInstance }),
  mapMode: "default",
  setMapMode: (mapMode: MapMode) => set({ mapMode }),
  posMarker: undefined,
  setPosMarker: (pos) => set({ posMarker: pos }),
  reloadVectorTileSourceFromLayer: (layerId: number | undefined) => {
    if (!layerId) return;
    const map = get().map;
    if (!map) return;
    const layer = map.getLayer(`${layerId}`);
    if (!layer) {
      return;
    }
    const sourceId = layer.source;
    const source = map.getSource(sourceId) as maplibregl.VectorTileSource;
    if (source) {
      const newUrl = `${source.tiles?.[0]}&t=${Date.now()}`;
      source.setTiles([newUrl]);
    }
  },
}));
