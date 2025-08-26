export interface ForecastValue {
  id?: number;
  value?: number;
  occursAt?: Date;
  featureType: string;
  featureId: number;
  featureName?: string;
  timeInterval?: number;
}
