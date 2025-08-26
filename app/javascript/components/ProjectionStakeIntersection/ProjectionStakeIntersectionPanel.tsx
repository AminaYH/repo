import React, { useEffect, useState } from "react";
import { useSelectionStore, useProjectionStore } from "../../store";

import Threats from "./Threats";
import Results from "./Results";

import type {
  HazardDisplayInterval,
  MapLayer,
  MapLayerMapBox,
} from "../../types";

type CurrentOptionType = "forecast" | "scenario";

const ProjectionStakeIntersectionPanel = ({
  show,
  filters,
  close,
  updateCount,
  forecastIntervals,
  stakeLayers,
  setLoading,
}: {
  show: boolean;
  filters: number[];
  close: () => void;
  updateCount: (count: number) => void;
  forecastIntervals: HazardDisplayInterval[] | undefined;
  stakeLayers: (MapLayer | MapLayerMapBox)[] | undefined;
  setLoading: (loading: boolean) => void;
}) => {
  const setSelected = useSelectionStore((state) => state.setSelected);
  const updatedStake = useSelectionStore((state) => state.updatedStake);
  const selectedProjection = useProjectionStore(
    (state) => state.selectedProjection
  );
  const [currentOptions, setCurrentOptions] = useState<{
    type: CurrentOptionType;
    id: string;
  }>();

  useEffect(() => {
    if (!selectedProjection) {
      setCurrentOptions(undefined);
      return;
    }
    if (selectedProjection.type === "multi-scenario") {
      setCurrentOptions({
        type: "scenario",
        id: selectedProjection.scenarios
          .map((scenario) => scenario.id.toString())
          .join("+"),
      });
    } else {
      setCurrentOptions({
        type: selectedProjection.type,
        id: selectedProjection.id.toString(),
      });
    }
  }, [selectedProjection]);

  return (
    <div id="sidebar-forecast-options" className={show ? "visible" : undefined}>
      <i
        className="fas fa-times icon-btn close-btn"
        onClick={() => close()}
      ></i>
      {currentOptions ? (
        <>
          <h1>Impacts</h1>
          {selectedProjection?.type !== "multi-scenario" && (
            <h4>{selectedProjection?.label}</h4>
          )}
          {currentOptions.type === "scenario" && (
            <div className="sidebar-stakes">
              <Threats
                stakeLayers={stakeLayers}
                legendFilters={filters}
                scenarioId={currentOptions.id}
                setSelected={setSelected}
                updateCount={updateCount}
                setLoading={setLoading}
              />
            </div>
          )}
          {currentOptions.type === "forecast" && (
            <div className="sidebar-stakes">
              <Results
                stakeLayers={stakeLayers}
                legendFilters={filters}
                forecastId={currentOptions.id}
                forecastDate={
                  selectedProjection?.issuedAt &&
                  new Date(selectedProjection?.issuedAt)
                }
                setSelected={setSelected}
                updateCount={updateCount}
                forecastIntervals={forecastIntervals}
                updatedStake={updatedStake}
                setLoading={setLoading}
              />
            </div>
          )}
        </>
      ) : (
        <h1>Pas de prévisions disponible</h1>
      )}
    </div>
  );
};
export default ProjectionStakeIntersectionPanel;
