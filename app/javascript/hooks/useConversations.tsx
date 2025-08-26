import { useQuery } from "@tanstack/react-query";
import { fetchConversations } from "../api";

const useStakeConversations = (baseUrl: string) => {
  return useQuery({
    queryKey: ["conversations", baseUrl],
    queryFn: () => fetchConversations(baseUrl),
    enabled: !!baseUrl,
  });
};

export default useStakeConversations;
