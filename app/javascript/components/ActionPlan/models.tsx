export interface ActionPlanParams {
  id?: number;
  plan?: ActionPlanModel;
  onCreate?: (ActionPlanModel) => void;
  showStakes?: boolean;
  clone?: boolean;
}
export interface ActionModel {
  id: number | undefined;
  index: number | undefined;
  title: string;
  type: string | undefined;
  specifications: object;
  crisisCells: number[];
}

export interface SimpleFeature {
  prio: number;
  featureId: number;
  featureType: string;
  label: string;
}

export interface SimpleLayer {
  id: number;
  name: string;
}
export interface ActionPlanModel {
  id: number | undefined;
  derived_from_id: number | undefined;
  name: string;
  comment: string;
  commentPlain: string;
  cost: number | undefined;
  costUnit: string | undefined;
  hazardLimitation: number | undefined;
  reputationImpact: number | undefined;
  actions: ActionModel[];
  assigned_to: number | undefined;
  implementationTime: string | undefined;
  validityTime: string | undefined;
  stakesRelation: string | undefined;
  impactedFeatures: SimpleFeature[];
  triggers: SimpleLayer[];
  validityTriggers: SimpleLayer[];
  organisationId: number | undefined;
}

export interface ActionTemplate {
  templates: { [propName: string]: { label: string; fields: string[] } };
  fields: { [propName: string]: { label: string; type: string } };
  sorted: string[];
}
