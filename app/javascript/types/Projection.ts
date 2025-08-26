import type { Hazard, HazardForecastAlternative } from "./Hazard";

export interface ForecastRaw {
  id: number;
  name: string;
  forecastAlternative: HazardForecastAlternative;
  forecastableModel: Hazard;
  issuedAt: string;
  featureResults?: ForecastFeatureResults;
}

export interface Forecast {
  id: number;
  type: "forecast";
  name: string;
  label: string;
  forecastAlternative: HazardForecastAlternative;
  forecastableModel: Hazard;
  issuedAt: string;
  featureResults?: ForecastFeatureResults;
  layers?: number[][];
}

export interface ForecastProjection {
  type: "forecast";
  value: Forecast;
}

export interface ForecastFeatureResult {
  [key: string]: number | [number, number];
}

export interface ForecastFeatureResults {
  [key: string]: ForecastFeatureResult;
}

export interface ScenarioFeatureResults {
  type: "FeatureCollection";
  features: ScenarioFeature[];
}

export interface ScenarioFeature {
  type: "Feature";
  properties: {
    [key: string]: number | string;
  };
  geometry: any;
}

export interface ScenarioFeatureResults {
  [key: string]: any;
}

export interface ScenarioRaw {
  id: number;
  name: string;
  layer: string;
  station?: string;
}

export interface Scenario {
  id: number;
  type: "scenario";
  name: string;
  label: string;
  layer: string;
}

export interface ScenarioWithStation extends Scenario {
  station: string;
  height: number;
}

export interface Station {
  id: number;
  name: string;
  type: string;
}

export interface ScenarioDataForCreation {
  organisation_id: number;
  reference_id: number;
  reference_type: string;
  reference_level: number;
}

export interface MultiScenario {
  type: "multi-scenario";
  scenarios: ScenarioWithStation[];
}

export type Projection = Forecast | Scenario | MultiScenario;
export type ProjectionType = "forecast" | "scenario" | "multi-scenario";
