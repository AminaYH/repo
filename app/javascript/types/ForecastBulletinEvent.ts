import { IEvent } from "./Event";

interface ForecastBulletin {
  id: number;
  name: string;
  issuedAt: Date;
  createdAt: Date;
  updatedAt: Date;
  forecastAlternativeId: number;
  url: string;
}

export default interface ForecastBulletinEvent extends IEvent {
  type: "Event::ForecastBulletin";
  eventableType: "ForecastBulletin";
  feature: object;
  eventable: ForecastBulletin;
}
