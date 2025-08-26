import { useMutation } from "@tanstack/react-query";
import { createConversation } from "../api";

import type { ConversationType, CreateConversationData } from "../types";

interface CreateConversationInput {
  baseUrl: string;
  contextDataToCreate: CreateConversationData;
}

const useCreateConversation = () => {
  return useMutation<ConversationType, Error, CreateConversationInput>({
    mutationFn: async ({ baseUrl, contextDataToCreate }) => {
      return await createConversation(baseUrl, contextDataToCreate);
    },
    onSuccess: () => {
      // invalidate or update relevant queries
    },
    onError: (error) => {
      console.error("Error creating stake conversation:", error);
    },
  });
};

export default useCreateConversation;
