import { TerrainSpecification } from "maplibre-gl";
import { User } from "./User";

export interface Map {
  id?: number;
  name: string;
  longitude: number;
  latitude: number;
  defaultZoom: number;
  version: 8;
  glyphs: string;
  sources: MapSources | MapSourcesMapBox;
  layers: (MapLayer | MapLayerMapBox)[];
  terrain: TerrainSpecification | undefined;
  users: User[];
  layerAggregations: any[];
  url: string;
  showResourcesOnMap?: boolean;
}

interface MapSources {
  [key: string]: MapSourceValue;
}

interface MapSourcesMapBox {
  [key: string]: MapSourceValue;
}

interface MapSourceValue {
  type: string;
  tiles: string[];
  url: string;
}

export interface MapLayer {
  id: string;
  name: string;
  type: string;
  layerType: string;
  publicNames: string[][];
  uuid: string;
  paint: {
    [key: string]: any;
  };
  source: string;
  sourceLayer: string;
  icon: string;
  layout: {
    [key: string]: any;
  };
  attributions: any;
  filter?: any;
  impactId: string | undefined;
  impactLayer: string | undefined;
}

export interface MapLayerMapBox {
  id: string;
  name?: string;
  type: string;
  "layer-type"?: string;
  "public-names"?: string[][];
  uuid?: string;
  paint: {
    [key: string]: any;
  };
  source: string;
  "source-layer": string;
  icon?: string;
  layout: {
    [key: string]: any;
  };
  attributions?: any;
  filter?: any;
}

export interface MapLayerAbstraction {
  id: string;
  name: string;
  layerType: string;
  publicNames: PlublicNames;
  selectable: boolean;
  uuid: string;
  visible: boolean;
  opacity: string;
  color: string;
  geomtype: string;
  spec: string;
  filter: any;
}

export interface PlublicNames {
  [key: string]: string;
}

export type MapMode = "default" | "edit" | "selection" | "routing";

export type Resources = {
  vehicles: any[];
  assets: any[];
  shelters: any[];
  images: any[];
};
export default Map;
