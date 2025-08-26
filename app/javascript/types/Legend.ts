export interface RawLegendNode {
  name: string;
  id?: number;
  children?: RawLegendNode[];
  visible?: boolean;
  parentId?: string;
  filter?: string | string[];
}

export interface LegendTreeNode {
  name: string;
  id?: number;
  parentId?: string;
  filter?: string | string[];
  children?: LegendTreeNode[];
  parent?: LegendTreeNode;
  visibilityState: VisibilityState;
  isSelectable: boolean;
  uniqueKey: string;
  hoverFilters: { id?: number; layerId: string; filter?: string[] }[];
}

export type VisibilityState = 0 | 1 | 2;
