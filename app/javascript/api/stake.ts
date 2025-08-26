import { fetchHandler } from "../utils";
import type { StakeGeometry } from "../types";

export const fetchStakeGeometry = async (
  layerId: string | undefined,
  id: number | undefined
): Promise<StakeGeometry> => {
  try {
    if (!layerId || !id) {
      throw new Error("Layer ID or stake ID are undefined");
    }
    const stakeGeometry = await fetchHandler(
      `/layers/${layerId}/features/${id}/geometry`
    );
    return stakeGeometry;
  } catch (error) {
    console.error("Error fetching stake geometry:", error);
    throw error;
  }
};

export const updateStakeGeometry = async (
  layerId: number | undefined,
  id: number | undefined,
  geometry: GeoJSON.Geometry
) => {
  try {
    if (!layerId || !id) {
      throw new Error("Layer ID or stake ID are undefined");
    }
    const response = await fetchHandler(
      `/layers/${layerId}/features/${id}/geometry`,
      {
        method: "PUT",
        headers: {
          "Content-Type": "application/json",
          "X-CSRF-Token":
            document.querySelector<HTMLMetaElement>('[name="csrf-token"]')
              ?.content || "",
        },
        body: JSON.stringify({ geometry }),
      }
    );
    return response as Promise<{ id: number; message: string }>;
  } catch (error) {
    console.error("Error fetching map data:", error);
    throw error;
  }
};
