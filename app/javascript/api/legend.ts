import { fetchHandler } from "../utils";
import type { RawLegendNode } from "../types";

export const fetchLegend = async (mapId: string): Promise<RawLegendNode[]> => {
  try {
    const legend = await fetchHandler(`/maps/${mapId}/legend.json`);
    return legend;
  } catch (error) {
    console.error("Error fetching legend:", error);
    throw error;
  }
};
