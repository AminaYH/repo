import { fetchHandler } from "../utils";

import type { Map } from "../types";

export const fetchMapData = async (id: string): Promise<Map> => {
  try {
    const mapData = await fetchHandler(`/maps/${id}.json`);
    return mapData;
  } catch (error) {
    console.error("Error fetching map data:", error);
    throw error;
  }
};
