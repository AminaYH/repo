import { fetchHandler } from "../utils";
import type { CrisisCell } from "../types";

export const fetchCrisisCells = async (): Promise<CrisisCell[]> => {
  try {
    const crisisCells = await fetchHandler(`/crisis_cells.json?`);
    return crisisCells;
  } catch (error) {
    console.error("Error fetching crisis cells:", error);
    throw error;
  }
};
