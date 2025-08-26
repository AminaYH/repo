export interface Shelter {
  id: number | undefined;
  location: object | undefined;
  comment: string | undefined;
  accommodationCapacity: number | undefined;
  accommodationFilling: number | undefined;
  mealCapacity: number | undefined;
  mealFilling: number | undefined;
  facilities: string[];
  services: string[];
  foodReserve: string | undefined;
  waterReserve: string | undefined;
  seasonFromDoy: number | undefined;
  seasonToDoy: number | undefined;
  timeEfficient: string | undefined;
  hazardLimitation: object;
}
