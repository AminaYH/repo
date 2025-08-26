import { fetchHandler } from "../utils";
import type { MessageType, CreateMessageData } from "../types";

export const fetchMessages = async (
  baseUrl: string | undefined
): Promise<MessageType[]> => {
  try {
    const response = await fetchHandler(`${baseUrl}/messages.json`);
    return response;
  } catch (error) {
    console.error("Error fetching messages:", error);
    throw error;
  }
};

export const createMessage = async (
  baseUrl: string,
  commentData: CreateMessageData
): Promise<MessageType> => {
  try {
    const response = await fetchHandler(`${baseUrl}/messages.json`, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "X-CSRF-Token":
          document.querySelector<HTMLMetaElement>('[name="csrf-token"]')
            ?.content || "",
      },
      body: JSON.stringify({ message: commentData }),
    });
    return response;
  } catch (error) {
    console.error("Error creating message:", error);
    throw error;
  }
};

export const deleteMessage = async (
  baseUrl: string,
  messageId: number
): Promise<void> => {
  try {
    await fetchHandler(`${baseUrl}/messages/${messageId}.json`, {
      method: "DELETE",
      headers: {
        "Content-Type": "application/json",
        "X-CSRF-Token":
          document.querySelector<HTMLMetaElement>('[name="csrf-token"]')
            ?.content || "",
      },
    });
  } catch (error) {
    console.error("Error deleting message:", error);
    throw error;
  }
};
