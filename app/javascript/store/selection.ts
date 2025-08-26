import { create } from "zustand";

import type {
  EditingStakes,
  EditingStakeGeometry,
  StakeProperties,
  SelectedStakeFiltered,
  Selection,
  Stake,
  HoveredStakes,
} from "../types";

interface SelectionStore {
  selected: Selection | undefined;
  setSelected: (selected: Selection) => void;
  selectedStakes: StakeProperties[];
  setSelectedStakes: (stakes: StakeProperties[]) => void;
  selectedStakesFiltered: SelectedStakeFiltered[];
  setSelectedStakesFiltered: (
    selectedStakesFiltered: SelectedStakeFiltered[]
  ) => void;
  clearSelection: () => void;

  editingStakes: EditingStakes;
  setEditingStakes: (editingStakes: EditingStakes) => void;
  updatedStake: Stake | undefined;
  setUpdatedStake: (stake: Stake) => void;

  editingStakeGeometry: EditingStakeGeometry | undefined;
  setEditingStakeGeometry: (
    editingStakeGeometry: EditingStakeGeometry | undefined
  ) => void;

  hoveredStakes: HoveredStakes[];
  setHoveredStakes: (hoveredStakes: HoveredStakes[]) => void;
}

export const useSelectionStore = create<SelectionStore>((set) => ({
  // Select
  selected: undefined,
  setSelected: (selected: Selection) => set({ selected }),
  selectedStakes: [],
  setSelectedStakes: (selectedStakes: StakeProperties[]) =>
    set({ selectedStakes }),
  selectedStakesFiltered: [],
  setSelectedStakesFiltered: (
    selectedStakesFiltered: SelectedStakeFiltered[]
  ) => set({ selectedStakesFiltered }),

  clearSelection: () =>
    set({
      selected: undefined,
      selectedStakes: [],
      selectedStakesFiltered: [],
    }),

  // Edit
  // Stake config
  editingStakes: [],
  setEditingStakes: (editingStakes: EditingStakes) => set({ editingStakes }),
  updatedStake: undefined,
  setUpdatedStake: (updatedStake: Stake) => set({ updatedStake }),

  // Stake geometry
  editingStakeGeometry: undefined,
  setEditingStakeGeometry: (
    editingStakeGeometry: EditingStakeGeometry | undefined
  ) => {
    set({ editingStakeGeometry });
  },

  // Hover
  hoveredStakes: [],
  setHoveredStakes: (hoveredStakes: HoveredStakes[]) => set({ hoveredStakes }),
}));
