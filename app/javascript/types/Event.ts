import FeatureResultOverrideEvent from "./FeatureResultOverrideEvent";
import ForecastBulletinEvent from "./ForecastBulletinEvent";

interface IEvent {
  action: string;
  details: any;
  type: string;
  eventableType: string;
  title: string;
  occuredAt: Date;
  color: string;
  icon: string;
  iconColor: string;
  createdBy: EventCreator;
  eventable: object;
}

interface EventCreator {
  id?: number | null;
  url?: string | null;
  name: string;
}

type Event = IEvent | FeatureResultOverrideEvent | ForecastBulletinEvent;

export default Event;

export type { IEvent };
