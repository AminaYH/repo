import { useMutation } from "@tanstack/react-query";
import { deleteMessage } from "../api";

interface DeleteMessageInput {
  baseUrl: string;
  messageId: number;
}

const useDeleteMessage = () => {
  return useMutation<void, Error, DeleteMessageInput>({
    mutationFn: async ({ baseUrl, messageId }) => {
      return await deleteMessage(baseUrl, messageId);
    },
    onSuccess: () => {
      // invalidate or update relevant queries
    },
    onError: (error) => {
      console.error("Error deleting message:", error);
    },
  });
};

export default useDeleteMessage;
