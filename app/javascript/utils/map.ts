import {
  type Map,
  type MapLayerMapBox,
  type MapLayerAbstraction,
  type RawLegendNode,
  type LegendTreeNode,
  type VisibilityState,
  type HazardDisplayInterval,
  type MapLayer,
} from "../types";

const SELECTED_COLOR = "#FFEE00";
const HOVER_COLOR = "#FFEE00";

export const createMapLayersAbstraction = (
  layers: MapLayer[]
): MapLayerAbstraction[] => {
  const storedBackground = localStorage.getItem("background");
  const mapLayersAbstraction = layers.map(
    ({
      id,
      name,
      layerType,
      publicNames,
      uuid,
      layout,
      paint,
      type,
      sourceLayer,
    }) => {
      let visible = layout.visibility === "visible";
      if (layerType === "background" && storedBackground) {
        visible = id === storedBackground;
      }
      return {
        id,
        name,
        layerType,
        publicNames: Object.fromEntries(publicNames),
        selectable: ["stake", "provider", "dynamic"].indexOf(layerType) >= 0,
        uuid: uuid,
        visible: visible,
        opacity: paint[type == "symbol" ? "icon" : camelize(type) + "Opacity"],
        color: paint[type == "symbol" ? "black" : camelize(type) + "Color"],
        geomtype: type == "symbol" ? "icon" : type,
        spec: sourceLayer,
        filter: null,
      };
    }
  );
  return mapLayersAbstraction;
};

export const camelize = (str: string) => {
  return str
    .replace(/(?:^\w|[A-Z]|\b\w|\s+)/g, function (match: any, index: any) {
      if (+match === 0) return ""; // or if (/\s+/.test(match)) for white spaces
      return index === 0 ? match.toLowerCase() : match.toUpperCase();
    })
    .replaceAll("-", "");
};

export const AddImpactLayersToMapLayers = (rawMapData: Map): Map => {
  return {
    ...rawMapData,
    layers: [
      ...rawMapData.layers,
      ...rawMapData.layers
        .filter(
          (layer) =>
            (layer as MapLayer).impactId && (layer as MapLayer).impactLayer
        )
        .map((layer) => {
          return {
            ...layer,
            // layerType: "impact",
            sourceLayer: (layer as MapLayer).impactLayer as string,
            id: layer.id + "-imp-" + (layer as MapLayer).impactId,
            paint:
              rawMapData.layers.find(
                (l) => l.id === (layer as MapLayer).impactId?.toString()
              )?.paint || layer.paint,
          };
        }),
    ],
  };
};

const formatMapDataToMapBoxStyle = (mapData: Map) => {
  return {
    ...mapData,
    sources: mapBoxizeKeys(mapData.sources),
    layers: mapData.layers.map((layer) => {
      const newLayer = mapBoxizeKeys(layer);
      for (const key in newLayer) {
        if (typeof newLayer[key] === "object") {
          newLayer[key] = mapBoxizeKeys(newLayer[key]);
        }
      }
      return newLayer;
    }),
  };
};

export const formatMapStyle = (
  originalMapData: Map,
  timeIntervals: HazardDisplayInterval[]
) => {
  // Add Impact Layers to Map Data Layers
  const mapDataWithImpacts = AddImpactLayersToMapLayers(originalMapData);

  // Map Layers Abstracted from Map Data Layers
  const mapLayersAbstraction = createMapLayersAbstraction(
    mapDataWithImpacts.layers as MapLayer[]
  );

  // format map data to mapbox style
  const mapData = formatMapDataToMapBoxStyle(mapDataWithImpacts);

  addSymbolStyle(mapData);
  addLayerPaintStyle(mapData.layers, timeIntervals);
  addLayersForSelectStyle(mapData);

  // Apply terrain visibility
  if (mapData.terrain && localStorage.getItem("terrain-visibility") === "false")
    mapData.terrain = undefined;

  return { mapData, mapLayersAbstraction };
};

const excluded = ["tileSize", "impactId", "impactLayer"];

export const mapBoxizeKeys = (obj: any) => {
  if (!obj || typeof obj !== "object") return obj;
  const newObj: any = {};
  for (const key of Object.keys(obj)) {
    const newKey = excluded.includes(key) ? key : toMapBoxCase(key);
    newObj[newKey] = obj[key];
  }
  return newObj;
};

export const toMapBoxCase = (camelCase: string): string => {
  if (camelCase) {
    const result = camelCase.replace(/([A-Z])/g, "-$1");
    return result.toLowerCase();
  }
  return "";
};

const addSymbolStyle = (mapData: Map) => {
  for (const layer of mapData.layers) {
    if (layer.type == "symbol") {
      if (layer.paint["icon-image"]) {
        layer.layout["icon-image"] = layer.paint["icon-image"];
        delete layer.paint["icon-image"];
      } else {
        layer.layout["icon-image"] = layer.icon;
        delete layer.paint["icon-style"];
      }
      layer.layout["icon-overlap"] = "always";
      layer.layout["icon-ignore-placement"] = true;
      if (layer.paint["icon-size"]) {
        layer.layout["icon-size"] = layer.paint["icon-size"];
        delete layer.paint["icon-size"];
      } else layer.layout["icon-size"] = 0.2;
      layer.layout["icon-padding"] = 5;
      layer.paint["icon-halo-color"] = [
        "case",
        ["boolean", ["feature-state", "selected"], false],
        SELECTED_COLOR,
        layer.paint["icon-halo-color"] || "transparent",
      ];
      layer.paint["icon-halo-width"] = 1;
      layer.paint["icon-halo-blur"] = 1;
      if (!layer.paint["no-label"]) {
        if (layer.name == "Station Vigicrue" || layer.paint["no-overlap"]) {
          layer.layout["text-allow-overlap"] = false;
          delete layer.paint["no-overlap"];
        } else {
          layer.layout["text-allow-overlap"] = true;
        }
        layer.layout["text-optional"] = true;
        layer.layout["text-field"] = "{label}";
        layer.layout["text-font"] = ["Open Sans Regular"];
        layer.layout["text-size"] = 14;
        layer.layout["text-offset"] = [0, 1.2];
        layer.layout["text-anchor"] = "top";

        layer.paint["text-color"] = "white";
        layer.paint["text-halo-color"] = "black";
        layer.paint["text-halo-width"] = 1;
      } else delete layer.paint["no-label"];
    }
  }
};

const lightenHexColor = (hex: string, amount: number = 30): string => {
  const parsed = hex.replace(/^#/, "");
  if (parsed.length !== 6) return hex; // handle short or invalid hex

  const lightenChannel = (value: number, amount: number) => {
    return Math.max(Math.min(255, Math.trunc(value * (1 + amount / 100))), 0);
  };

  const r = lightenChannel(parseInt(parsed.slice(0, 2), 16), amount);
  const g = lightenChannel(parseInt(parsed.slice(2, 4), 16), amount);
  const b = lightenChannel(parseInt(parsed.slice(4, 6), 16), amount);

  return (
    "#" +
    r.toString(16).padStart(2, "0") +
    g.toString(16).padStart(2, "0") +
    b.toString(16).padStart(2, "0")
  );
};

const addLayerPaintStyle = (
  layers: MapLayerMapBox[],
  timeIntervals: HazardDisplayInterval[]
) => {
  const dysInBaseDefinition = [
    "let",
    "dys_in",
    ["number", ["feature-state", "dys_in"], 9999],
  ];
  const hoverPaintColorCase: any[] = [
    [
      "all",
      ["==", ["feature-state", "hover"], true],
      ["==", ["var", "dys_in"], 9999],
    ],
    HOVER_COLOR,
  ];
  const timeIntervalPaintColorCases: any[] = [];
  const timeIntervalPaintExtrusionColorCases: any[] = [];
  const timeIntervalLineWidthCases: any[] = [];
  for (const interval of timeIntervals) {
    if (interval.color) {
      timeIntervalPaintColorCases.push(
        [
          "all",
          ["!=", ["feature-state", "hover"], true],
          ["<=", ["var", "dys_in"], interval.to],
        ],
        interval["color"],
        [
          "all",
          ["==", ["feature-state", "hover"], true],
          ["<=", ["var", "dys_in"], interval.to],
        ],
        lightenHexColor(interval["color"], 40)
      );
      timeIntervalPaintExtrusionColorCases.push(
        [
          "all",
          ["!=", ["feature-state", "selected"], true],
          ["<=", ["var", "dys_in"], interval.to],
        ],
        lightenHexColor(interval["color"], -25),
        [
          "all",
          ["==", ["feature-state", "selected"], true],
          ["<=", ["var", "dys_in"], interval.to],
        ],
        interval["color"]
      );
    }
    // for interval higher than 9999, we want to keep the default values
    if (interval.from >= 9999) {
      continue;
    }
    timeIntervalLineWidthCases.push(["<=", ["var", "dys_in"], interval.to], 6);
  }

  layers
    .filter(
      (l) =>
        ["stake", "dynamic"].includes(l["layer-type"] as string) &&
        l.name !== "Quartier d'habitation"
    )
    .forEach((l) => {
      const defaultPaint = { ...l.paint };
      const defaultPaintColor = defaultPaint[`${l.type}-color`] || "#000";

      if (l.type !== "symbol") {
        const prefix = l.type;

        l.paint[`${prefix}-color`] = [
          ...dysInBaseDefinition,
          [
            "case",
            ...hoverPaintColorCase,
            ...timeIntervalPaintColorCases,
            defaultPaintColor,
          ],
        ];
      } else if (l.type == "symbol") {
        l.paint["icon-halo-color"] = [
          ...dysInBaseDefinition,
          [
            "case",
            ["boolean", ["feature-state", "hover"], false],
            HOVER_COLOR,
            ["boolean", ["feature-state", "selected"], false],
            SELECTED_COLOR,
            ...timeIntervalPaintColorCases,
            "transparent",
          ],
        ];
        l.paint["icon-color"] = [
          ...dysInBaseDefinition,
          [
            "case",
            ...hoverPaintColorCase,
            ["<=", ["var", "dys_in"], 3],
            "#FFFFFF",
            l.paint["icon-color"] || "#000000",
          ],
        ];
      }

      if (l.type == "fill-extrusion") {
        l.paint["fill-extrusion-color"] = [
          ...dysInBaseDefinition,
          [
            "case",
            ...hoverPaintColorCase,
            ...timeIntervalPaintExtrusionColorCases,
            ["==", ["feature-state", "selected"], true],
            defaultPaintColor,
            lightenHexColor(defaultPaintColor, -25),
          ],
        ];
      }
    });
};

const addLayersForSelectStyle = (mapData: Map) => {
  const newLayers = (mapData.layers as MapLayerMapBox[]).reduce<
    MapLayerMapBox[]
  >((acc, layer) => {
    if (["raster", "symbol", "fill-extrusion"].includes(layer.type)) return acc;

    const baseLayer: MapLayerMapBox = {
      id: `${layer.id}-sel`,
      source: layer.source,
      "source-layer": layer["source-layer"],
      type: "line",
      paint: {
        "line-color": SELECTED_COLOR,
        "line-opacity": [
          "case",
          ["boolean", ["feature-state", "selected"], false],
          1,
          0,
        ],
      },
      layout: {},
    };

    if (layer.type === "line") {
      const originalPaint = structuredClone(layer.paint);
      baseLayer.paint = {
        ...originalPaint,
        ...baseLayer.paint,
        "line-gap-width": originalPaint["line-width"] || 1,
        "line-width": 2,
        "line-blur": 2,
      };
    } else {
      // Specific case for "Quartier d'habitation" select and hover
      if (layer.name === "Quartier d'habitation") {
        baseLayer.paint = {
          ...baseLayer.paint,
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
          "line-width": [
            "case",
            ["boolean", ["feature-state", "selected"], false],
            8,
            ["boolean", ["feature-state", "hover"], false],
            2,
            1,
          ],
          "line-blur": 0,
        };
      } else {
        baseLayer.paint = {
          ...baseLayer.paint,
          "line-width": 8,
          "line-blur": 0,
        };
      }
    }

    acc.push(baseLayer);
    return acc;
  }, []);

  mapData.layers.push(...newLayers);
  mapData.layers
    .filter((l) => l.id?.indexOf("-imp-") >= 0)
    .forEach((l) => {
      mapData.layers.splice(
        mapData.layers.findIndex((l) => l.type == "symbol"),
        0,
        mapData.layers.splice(mapData.layers.indexOf(l), 1)[0]
      );
    });
};

export const applyLayout = (
  mapData: Map,
  mapLayerAbstractions: MapLayerAbstraction[]
) => {
  for (const l of mapLayerAbstractions) {
    const layer = mapData.layers.find(
      (lay) => lay.id === l.id
    ) as MapLayerMapBox;
    layer.layout.visibility = l.visible ? "visible" : "none";
    if (l.filter) layer.filter = l.filter;
  }
};

const buildLegendDictionnay = (legendLayers: LegendTreeNode[]) => {
  const legendDictionnary: Record<string, VisibilityState> = {};
  legendLayers.forEach((layer) => {
    const key = getLegendTreeNodeUniqueKey(layer);
    legendDictionnary[key] = layer.visibilityState;
    if (layer.children) {
      Object.assign(legendDictionnary, buildLegendDictionnay(layer.children));
    }
  });
  return legendDictionnary;
};

export const saveLegendToLocalStorage = (
  id: string,
  legendLayers: LegendTreeNode[]
) => {
  const legendDictionnary = buildLegendDictionnay(legendLayers);
  localStorage.setItem(`${id}-legend`, JSON.stringify(legendDictionnary));
};

const getLegendTreeNodeUniqueKey = (legendTreeNode: LegendTreeNode) => {
  if (legendTreeNode.id) return legendTreeNode.id.toString();
  if (legendTreeNode.parent) {
    return `${legendTreeNode.parent.id || legendTreeNode.parent.name}-${
      legendTreeNode.name
    }`;
  }

  return legendTreeNode.name;
};

export const getVisibility = (
  visibilityDictionary: Record<string, VisibilityState>,
  item: LegendTreeNode
): VisibilityState => {
  const key = getLegendTreeNodeUniqueKey(item);
  return visibilityDictionary[key] ?? item.visibilityState;
};

export const getLegendVisibilityDictionary = (id: string) => {
  const localStorageLegendKey = `${id}-legend`;
  const rawLegendVisibilityDictionary = localStorage.getItem(
    localStorageLegendKey
  );
  return rawLegendVisibilityDictionary
    ? JSON.parse(rawLegendVisibilityDictionary)
    : {};
};

const buildMapFilter = (filter: string | string[] | undefined): string[] => {
  if (!filter) return [];
  if (typeof filter === "string") {
    const [variable, value] = filter.split("=");
    return ["==", variable, value.trim().replace(/^['"\s]+|['"\s]+$/g, "")];
  } else {
    return filter;
  }
};

const getHoverFilters = (
  layer: LegendTreeNode
): { id?: number; layerId: string; filter?: string[] }[] => {
  if (layer.name === "Quartier d'habitation") {
    return [];
  }
  if (layer.filter) {
    const parent = layer.parent;
    if (!parent) return [];
    const filter = buildMapFilter(layer.filter);
    return [
      {
        layerId: (parent.id as number).toString(),
        filter,
      },
    ];
  } else {
    const allLayerIdsFromParent = getRecursiveLayerIds(layer);
    const hoverFilters = allLayerIdsFromParent.map((id: number) => ({
      layerId: id.toString(),
    }));
    return hoverFilters;
  }
};

const getRecursiveLayerIds = (layer: LegendTreeNode): number[] => {
  const ids: number[] = [];
  if (layer.id) {
    ids.push(layer.id);
  }
  if (layer.children) {
    layer.children.forEach((child) => {
      ids.push(...getRecursiveLayerIds(child));
    });
  }
  return ids;
};

export const buildLegendTree = (
  visibilityDictionary: Record<string, VisibilityState>,
  data: RawLegendNode[],
  parent: LegendTreeNode | undefined = undefined
): LegendTreeNode[] => {
  return data.map((item) => {
    const { id, name, visible, children: rawChildren, parentId, filter } = item;
    const legendNode: LegendTreeNode = {
      id,
      name,
      filter,
      parentId,
      parent,
      isSelectable: item.id || item.filter ? true : false,
      visibilityState: visible === true ? 1 : 0,
      uniqueKey: "",
      hoverFilters: [],
    };
    if (rawChildren && rawChildren.length > 0) {
      legendNode.children = buildLegendTree(
        visibilityDictionary,
        rawChildren,
        legendNode
      );
    }
    legendNode.visibilityState = getVisibility(
      visibilityDictionary,
      legendNode
    );
    legendNode.uniqueKey = getLegendTreeNodeUniqueKey(legendNode);
    legendNode.hoverFilters = getHoverFilters(legendNode);
    return legendNode;
  });
};

export const findLegendNodeById = (
  legendTree: LegendTreeNode[],
  nodeId: string
): LegendTreeNode | null => {
  //to-do : choose between number or string for ids
  const nodeIdConvertedToNumber = Number(nodeId);
  let found =
    legendTree.find((node) => node.id === nodeIdConvertedToNumber) || null;
  if (found) return found;
  for (const node of legendTree) {
    found = findLegendNodeById(node.children ?? [], nodeId);
    if (found) return found;
  }
  return null;
};

export const initMapLayersVisibility = (
  mapLayers: MapLayerAbstraction[],
  legendTree: LegendTreeNode[]
) => {
  const withLegendVisibility = applyLegendVisibilityOnMapLayers(
    mapLayers,
    legendTree
  );
  const withDynamicVisibility =
    applyDynamicLayersVisibilityOnMapLayers(withLegendVisibility);
  const withStationsVisibility = applyProviderLayersVisibilityOnMapLayers(
    withDynamicVisibility
  );

  return withStationsVisibility;
};

export const applyLegendVisibilityOnMapLayers = (
  mapLayers: MapLayerAbstraction[],
  legendTree: LegendTreeNode[]
) => {
  return mapLayers.map((layer) => {
    const legendEntry = findLegendNodeById(legendTree, layer.id);
    if (!legendEntry) return layer;

    const updatedLayer = { ...layer };

    if (legendEntry.visibilityState === 2) {
      updatedLayer.visible = true;
      if (legendEntry?.children && legendEntry.children.length > 0) {
        updatedLayer.filter = [
          "any",
          ...legendEntry.children
            .filter((c) => c.visibilityState === 1)
            .map((c) => {
              return buildMapFilter(c.filter);
            }),
        ];
      }
    } else {
      updatedLayer.visible = legendEntry.visibilityState === 1;
      updatedLayer.filter = null;
    }

    return updatedLayer;
  });
};

export const applyDynamicLayersVisibilityOnMapLayers = (
  mapLayers: MapLayerAbstraction[]
) => {
  const dynamicLayersVisibilityRaw = localStorage.getItem(
    "dynamic-layers-visibility"
  );

  const isDynamicLayersVisible = dynamicLayersVisibilityRaw === "true";
  const newMapLayers = mapLayers.map((layer) => {
    if (layer.layerType === "dynamic") {
      return { ...layer, visible: isDynamicLayersVisible };
    }
    return layer;
  });
  return newMapLayers;
};

const applyProviderLayersVisibilityOnMapLayers = (
  mapLayers: MapLayerAbstraction[]
) => {
  const providerLayersVisibilityRaw = localStorage.getItem(
    "provider-layers-visibility"
  );
  const isProviderLayersVisible = providerLayersVisibilityRaw !== "false";
  const newMapLayers = mapLayers.map((layer) => {
    if (layer.layerType === "provider") {
      return { ...layer, visible: isProviderLayersVisible };
    }
    return layer;
  });
  return newMapLayers;
};
