import { fetchHandler } from "../utils";
import type { Hazard, HazardItem } from "../types";

export const fetchHazards = async (): Promise<HazardItem[]> => {
  try {
    const hazards = await fetchHandler(`/forecastable_models.json`);
    return hazards;
  } catch (error) {
    console.error("Error fetching hazards:", error);
    throw error;
  }
};

export const fetchHazard = async (
  forecastableModelId: number | undefined
): Promise<Hazard> => {
  try {
    if (!forecastableModelId) {
      throw new Error("Forecastable Model ID are undefined");
    }
    const hazard = await fetchHandler(
      `/forecastable_models/${forecastableModelId}.json`
    );
    return hazard;
  } catch (error) {
    console.error("Error fetching hazard:", error);
    throw error;
  }
};
export default fetchHazard;
