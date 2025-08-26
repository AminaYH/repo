import { useQuery } from "@tanstack/react-query";
import { fetchStakeGeometry } from "../api";
import { EditingStakeGeometry } from "../types";

const useStakeGeometry = (
  editingStakeGeometry: EditingStakeGeometry | undefined
) => {
  const id = editingStakeGeometry?.id;
  const layerId = editingStakeGeometry?.layerId;
  return useQuery({
    queryKey: ["stake-geometry", layerId, id],
    queryFn: () => fetchStakeGeometry(layerId, id),
    enabled: !!id && !!layerId,
    gcTime: 0,
  });
};

export default useStakeGeometry;
