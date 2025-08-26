import { useQuery } from "@tanstack/react-query";
import { fetchContexts } from "../api";

const useContexts = () => {
  return useQuery({
    queryKey: ["contexts"],
    queryFn: () => fetchContexts(),
  });
};

export default useContexts;
