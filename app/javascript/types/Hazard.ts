export interface Hazard {
  id: number;
  name: string;
  displayIntervals?: HazardDisplayInterval[];
  forecastAlternatives: HazardForecastAlternative[];
  functionalType: string;
  latestBulletinId: number;
  variableName: string;
  unit: string | undefined;
  hasThreats: boolean;
  layerPaint: { [key: string]: any };
  timeIntervals: TimeInterval[];
}

export interface TimeInterval {
  to: number;
  from: number;
}

export interface HazardDisplayInterval {
  id?: number;
  from: number;
  to: number;
  checked?: boolean;
  name?: string;
  color?: string;
}

export interface HazardForecastAlternative {
  name: string;
}

export interface HazardItem {
  id: number;
  name: string;
}
