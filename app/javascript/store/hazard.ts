import { create } from "zustand";

interface HazardStore {
  selectedHazardId: number | undefined;
  setSelectedHazardId: (selectedHazardId: number) => void;
}

export const useHazardStore = create<HazardStore>((set) => ({
  selectedHazardId: undefined,
  setSelectedHazardId: (selectedHazardId: number) => set({ selectedHazardId }),
}));
