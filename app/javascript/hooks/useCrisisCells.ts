import { useQuery } from "@tanstack/react-query";
import { fetchCrisisCells } from "../api";

const useContexts = () => {
  return useQuery({
    queryKey: ["crisis-cells"],
    queryFn: () => fetchCrisisCells(),
  });
};

export default useContexts;
