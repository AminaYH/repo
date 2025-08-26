import { useMutation } from "@tanstack/react-query";
import { createMessage } from "../api";

import { MessageType, CreateMessageData } from "../types";

interface CreateMessageInput {
  baseUrl: string;
  createMessageData: CreateMessageData;
}

const useCreateMessage = () => {
  return useMutation<MessageType, Error, CreateMessageInput>({
    mutationFn: async ({ baseUrl, createMessageData }: CreateMessageInput) => {
      return await createMessage(baseUrl, createMessageData);
    },
    onSuccess: () => {
      // invalidate or update relevant queries
    },
    onError: (error) => {
      console.error("Error creating message:", error);
    },
  });
};

export default useCreateMessage;
