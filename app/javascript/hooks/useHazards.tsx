import { useQuery } from "@tanstack/react-query";
import { fetchHazards } from "../api";

const useHazards = () => {
  return useQuery({
    queryKey: ["hazards"],
    queryFn: () => fetchHazards(),
  });
};
export default useHazards;
