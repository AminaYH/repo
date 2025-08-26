export interface FeatureDependencyConfig {
  id: number;
  layerId: number;
  dependencyId: number;
  createdAt: Date;
  updatedAt: Date;
  featureAttribute: string;
  dependencyAttribute: string;
}
