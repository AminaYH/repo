import { fetchHandler } from "../utils";
import type { ConversationType, CreateConversationData } from "../types";

export const fetchConversations = async (
  baseUrl: string
): Promise<ConversationType[]> => {
  try {
    const conversations = await fetchHandler(`${baseUrl}/conversations.json`);
    return conversations;
  } catch (error) {
    console.error("Error fetching conversations:", error);
    throw error;
  }
};

export const createConversation = async (
  baseUrl: string | undefined,
  contextDataToCreate: CreateConversationData
): Promise<ConversationType> => {
  try {
    const response = await fetchHandler(`${baseUrl}/conversations.json`, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "X-CSRF-Token":
          document.querySelector<HTMLMetaElement>('[name="csrf-token"]')
            ?.content || "",
      },
      body: JSON.stringify({
        conversation: {
          context_id: contextDataToCreate.contextId,
          visibility: contextDataToCreate.visibility,
          crisis_cell_id: contextDataToCreate.crisisCellId,
        },
      }),
    });
    return response;
  } catch (error) {
    console.error("Error creating conversation:", error);
    throw error;
  }
};

export const deleteConversation = async (
  baseUrl: string | undefined,
  conversationId: number
): Promise<void> => {
  try {
    await fetchHandler(`${baseUrl}/conversations/${conversationId}.json`, {
      method: "DELETE",
      headers: {
        "Content-Type": "application/json",
        "X-CSRF-Token":
          document.querySelector<HTMLMetaElement>('[name="csrf-token"]')
            ?.content || "",
      },
    });
  } catch (error) {
    console.error("Error deleting conversation:", error);
    throw error;
  }
};
