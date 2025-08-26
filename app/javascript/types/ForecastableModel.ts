export interface TimeInterval {
  from: number;
  to: number;
  color: string;
}

export interface ForecastableModel {
  id: number;
  name: string;
  forecastedType: string;
  attributeName: string;
  forecastAlternatives: string[];
  intervalType: string;
  forecastableModelEntries: number[];
  timeIntervals: TimeInterval[];
  forecastedTypeLayerId: number;
  requirementIds: number[];
  url?: string;
  layerFeatureEvaluatorIds?: number[];
}
