export interface layerFeatureEvaluator {
  id: number;
  config: string;
  featureVariableId: number;
  forecastableModelId: number;
  type: string;
  uuid: string;
  hasFeatureVariable: boolean;
}
