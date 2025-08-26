import { useQuery } from "@tanstack/react-query";
import { fetchScenarioFeatureResults } from "../api";

import type {
  Projection,
  Scenario,
  MultiScenario,
  MapLayerAbstraction,
} from "../types";

const useScenarioFeatureResults = (
  mapLayers: MapLayerAbstraction[],
  selectedProjection: Projection | undefined
) => {
  const specificLayerId = mapLayers.find(
    (layer) => layer.spec === "troncons_de_route"
  )?.id;
  let scenarioIds: number[] = [];

  if (selectedProjection?.type === "scenario") {
    scenarioIds = [(selectedProjection as Scenario)?.id];
  } else if (selectedProjection?.type === "multi-scenario") {
    scenarioIds = (selectedProjection as MultiScenario)?.scenarios.map(
      (scenario) => scenario.id
    );
  }

  const query = useQuery({
    queryKey: ["scenario-feature-results", specificLayerId, scenarioIds],
    queryFn: () => fetchScenarioFeatureResults(specificLayerId, scenarioIds),
    enabled:
      !!specificLayerId &&
      !!scenarioIds &&
      scenarioIds.length > 0 &&
      (selectedProjection?.type === "scenario" ||
        selectedProjection?.type === "multi-scenario"),
    gcTime: 30 * 50 * 1000,
  });
  return query;
};
export default useScenarioFeatureResults;
