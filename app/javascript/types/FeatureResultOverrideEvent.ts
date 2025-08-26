import { IEvent } from "./Event";

interface FeatureResultOverrideEventDetails {
  isFunctional: boolean;
  wasFunctional: boolean;
  newStatusTimespan: number;
  oldStatusTimespan: number;
  featureTypeName: string;
  featureName: string;
  featureId: number;
}

export default interface FeatureResultOverrideEvent extends IEvent {
  type: "Event::FeatureResultOverride";
  eventableType: "FeatureResultOverride";
  details: FeatureResultOverrideEventDetails;
  feature: object;
}
