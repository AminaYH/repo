interface ActiveStorageBlob {
  filename: string;
  contentType: string;
  byteSize: number;
  checksum: string;
  createdAt: string;
  url: string;
}

export interface Layer {
  id: number;
  name: string;
  featureClassName: string;
  url?: string;
  sourceUrl?: string;
  layers?: string;
  projection: string;
  locale: string;
  format: string;
  version: string;
  tiled: boolean;
  zIndex: number;
  isVisibleByDefault: boolean;
  organisationId?: number;
  layerSourceId: number;
  layerTypeId: number;
  originalLayerId?: number;
  groupOptions: object;
  geometryType: string;
  paint: string;
  isImported: boolean;
  workspace: string;
  sqlTable: string;
  featureType: string;
  featureVariableIds: number[];
  dependentLayerIds: number[];
  featureDependencyConfigIds: number[];
  featureDependentConfigIds: number[];
  attributions: string;
  opacityByDefault: number;
  layerUrl: string;
  importError?: string;
  shapefile?: ActiveStorageBlob;
  shapefileUrl?: string;
  iconSvgPath?: string;
  iconSvgContent?: string;
  icon?: ActiveStorageBlob;
  labelFormat?: string;
  grouppedIn?: string;
  parentFilter?: string;
  zoomLevel?: number;
}
