import { useQuery } from "@tanstack/react-query";
import { fetchHazard } from "../api";
import { formatTimeIntervals } from "../utils";

const useHazard = (id: number | undefined) => {
  return useQuery({
    queryKey: ["hazard", id],
    queryFn: () => fetchHazard(id),
    enabled: !!id,
    select: (hazard) => {
      const timeIntervals = formatTimeIntervals(hazard.displayIntervals);
      return {
        hazard,
        timeIntervals,
      };
    },
  });
};
export default useHazard;
