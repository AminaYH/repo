import { FeatureDependencyConfig } from "../../types/FeatureDependencyConfig";
import { FeatureVariable } from "../../types/FeatureVariable";
import { ForecastableModel } from "../../types/ForecastableModel";
import { Layer } from "../../types/Layer";
import { layerFeatureEvaluator } from "../../types/LayerFeatureEvaluator";
import { Requirement } from "../../types/Requirement";

export interface IConfiguratorStoreFeatureVariable extends FeatureVariable {
  requirements?: IConfiguratorStoreRequirement[];
}

export interface IConfiguratorStoreRequirement extends Requirement {
  featureDependency?: IConfiguratorStoreFeatureDependencyConfig;
}

export interface IConfiguratorStoreFeatureDependencyConfig
  extends FeatureDependencyConfig {
  dependent?: Layer;
}

export interface IConfiguratorLayerFeatureEvaluator
  extends layerFeatureEvaluator {
  featureVariable?: IConfiguratorStoreFeatureVariable;
}

export interface IConfiguratorStoreForecastableModel extends ForecastableModel {
  forecastedLayer?: Layer;
  layerFeatureEvaluators?: IConfiguratorLayerFeatureEvaluator[];
}

export interface IConfiguratorStore {
  forecastableModel: IConfiguratorStoreForecastableModel;
}
