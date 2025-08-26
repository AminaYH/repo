export interface Stake {
  id: number;
  rank: number;
  label: string;
  source: string;
  sourceLayer: string;
  featureType: string;
  layerName: string;
  layerId: number;
  properties: StakeProperties;
}

export interface StakeProperties {
  center: string;
  bounding_box: string;
  label: string;
  id: number;
  layerId: string;
  layerName: string;
  _configurable: boolean;
  _info: string;
  _isGeometryEditable: boolean;
}

export interface StakeGeometry {
  id: number;
  layerId: number;
  geometry: GeoJSON.Geometry;
}
