import { useQuery } from "@tanstack/react-query";
import { fetchMapData } from "../api";

import type { RawLegendNode } from "../types/";

const useMapData = (mapId: string, legend: RawLegendNode[] | undefined) => {
  return useQuery({
    queryKey: ["map", mapId],
    queryFn: () => fetchMapData(mapId),
    enabled: !!mapId && !!legend,
  });
};
export default useMapData;
