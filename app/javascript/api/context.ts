import { fetchHandler } from "../utils";
import type { Context, CreateContextData } from "../types";

export const fetchContexts = async (): Promise<Context[]> => {
  try {
    const contexts = await fetchHandler(`/contexts.json?`);
    return contexts;
  } catch (error) {
    console.error("Error fetching contexts:", error);
    throw error;
  }
};

export const createContext = async (
  contextDataToCreate: CreateContextData
): Promise<Context> => {
  try {
    const response = await fetchHandler(`/contexts.json`, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "X-CSRF-Token":
          document.querySelector<HTMLMetaElement>('[name="csrf-token"]')
            ?.content || "",
      },
      body: JSON.stringify({
        context: {
          title: contextDataToCreate.title,
          context_type: contextDataToCreate.contextType,
          start_date: contextDataToCreate.startDate,
          end_date: contextDataToCreate.endDate,
          organisation_id: contextDataToCreate.organisationId,
        },
      }),
    });
    return response;
  } catch (error) {
    console.error("Error creating context:", error);
    throw error;
  }
};
