import { useQuery } from "@tanstack/react-query";
import { fetchLegend } from "../api";

const useLegend = (mapId: string) => {
  return useQuery({
    queryKey: ["legend", mapId],
    queryFn: () => fetchLegend(mapId),
    enabled: !!mapId,
  });
};
export default useLegend;
