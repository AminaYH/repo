import { useMutation } from "@tanstack/react-query";
import { deleteConversation } from "../api";

interface DeleteConversationInput {
  baseUrl: string;
  conversationId: number;
}

const useDeleteConversation = () => {
  return useMutation<void, Error, DeleteConversationInput>({
    mutationFn: async ({ baseUrl, conversationId }) => {
      return await deleteConversation(baseUrl, conversationId);
    },
    onSuccess: () => {
      // invalidate or update relevant queries
    },
    onError: (error) => {
      console.error("Error deleting conversation:", error);
    },
  });
};

export default useDeleteConversation;
