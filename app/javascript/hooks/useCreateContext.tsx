import { useMutation } from "@tanstack/react-query";
import { createContext } from "../api";

import { Context, CreateContextData } from "../types";

const useCreateContext = () => {
  return useMutation<Context, Error, CreateContextData>({
    mutationFn: async (contextDataToCreate: CreateContextData) => {
      return await createContext(contextDataToCreate);
    },
    onSuccess: () => {
      // invalidate or update relevant queries
    },
    onError: (error) => {
      console.error("Error creating context:", error);
    },
  });
};

export default useCreateContext;
