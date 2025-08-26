import { Address } from "./Address";
import { Stake } from "./Stake";

export type Selection = Stake | Address | undefined;

export interface SelectedStakeFiltered {
  id: number;
  layerId: string;
  label: string;
}

export type EditingStakes = (string | number)[][];

export type EditingStakeGeometry = {
  layerId: string;
  id: number;
};

export type EditedStakeGeometry = {
  layerId: number;
  id: number;
  geometry: GeoJSON.Geometry;
};

export interface HoveredStakes {
  id: number;
  layerId: string;
}
