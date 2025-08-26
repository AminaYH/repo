import { useQuery } from "@tanstack/react-query";
import { fetchResourceData } from "../api/resource";
import { Resources } from "../types/Map";

const useResourceData = (showResourcesOnMap: boolean | undefined) => {
  return useQuery<Resources>({
    queryKey: ["resources"],
    queryFn: () => fetchResourceData(),
    enabled: !!showResourcesOnMap,
  });
};

export default useResourceData;
