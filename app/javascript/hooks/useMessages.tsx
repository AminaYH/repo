import { useQuery } from "@tanstack/react-query";
import { fetchMessages } from "../api";

const useMessages = (baseUrl: string | undefined) => {
  return useQuery({
    queryKey: ["messages", baseUrl],
    queryFn: () => fetchMessages(baseUrl),
    enabled: !!baseUrl,
  });
};

export default useMessages;
