import { useMutation } from "@tanstack/react-query";
import { updateStakeGeometry } from "../api";

interface UpdateStakeGeometryInput {
  layerId: number;
  id: number;
  geometry: GeoJSON.Geometry;
}

interface UpdateStakeGeometryResponse {
  id: number;
  message: string;
}

const useUpdateStakeGeometry = () => {
  return useMutation<
    UpdateStakeGeometryResponse,
    Error,
    UpdateStakeGeometryInput
  >({
    mutationFn: async ({ layerId, id, geometry }) => {
      return await updateStakeGeometry(layerId, id, geometry);
    },
    onSuccess: () => {
      // invalidate or update relevant queries
    },
    onError: (error) => {
      console.error("Error updating stake geometry:", error);
    },
  });
};

export default useUpdateStakeGeometry;
