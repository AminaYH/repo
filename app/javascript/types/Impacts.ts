export interface DiscreteImpact {
  total: number;
  impacted: number;
}

export interface AreaImpact {
  h: number;
  area: number | string;
}

export interface LengthImpact {
  h: number;
  length: number | string;
}

export interface PopulationImpact {
  population: number;
  children: number;
  elders: number;
}

export interface Impact {
  areas: AreaImpact[];
  buildings: DiscreteImpact[];
  roads: DiscreteImpact;
  lengths: LengthImpact[];
  population: PopulationImpact;
}
export interface ImpactedFeature {
  id: number;
  commune: string;
  criticallity: number;
  label: string;
  layerId: number;
  scenarioId: number;
  impact: Impact;
}

export interface Threats {
  [key: number]: ImpactedFeature[];
}
