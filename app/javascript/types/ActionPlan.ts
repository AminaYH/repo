import { Asset } from "./Asset";

export interface ActionPlan {
  id: number;
  name: string;
  comment: string;
  commentPlain: string;
  cost: number | null;
  costUnit: string | undefined;
  hazardLimitation: number | null;
  reputationImpact: number | null;
  stakesRelation: string;
  staff: number;
  skills: string;
  assets: Asset[];
  actions: Action[];
  implementationTime: string | null;
  validityTime: string | null;
  implementationTimeSec: string | null;
  validityTimeSec: string | null;
  triggers: Trigger[];
  validityTriggers: Trigger[];
  organisationId: number;
}

interface Action {
  id: number | undefined;
  index: number | undefined;
  title: string;
  type: string | undefined;
  specifications: object;
  crisisCells: number[];
}

interface Trigger {
  id: number;
  name: string;
}
