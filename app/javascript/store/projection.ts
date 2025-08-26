import { create } from "zustand";

import type { Projection } from "../types";

interface ProjectionStore {
  selectedProjection: Projection | undefined;
  setSelectedProjection: (projection: Projection | undefined) => void;
}

export const useProjectionStore = create<ProjectionStore>((set) => ({
  selectedProjection: undefined,
  setSelectedProjection: (selectedProjection: Projection | undefined) =>
    set({ selectedProjection }),
}));
