import { fetchHandler } from "../utils";

import type {
  ForecastRaw,
  ScenarioRaw,
  ForecastFeatureResults,
  ScenarioFeatureResults,
} from "../types";

export const fetchProjections = async (
  forecastableModelId: string
): Promise<{ forecasts: ForecastRaw[]; scenarios: ScenarioRaw[] }> => {
  try {
    const [forecasts, scenarios] = await Promise.all([
      fetchForecats(forecastableModelId),
      fetchScenarios(forecastableModelId),
    ]);

    return { forecasts, scenarios };
  } catch (error) {
    console.error("Error fetching projections:", error);
    throw error;
  }
};

const fetchForecats = async (
  forecastableModelId: string
): Promise<ForecastRaw[]> => {
  const forecasts = await fetchHandler(
    `/forecastable_models/${forecastableModelId}/forecast_bulletins.json`
  );
  return forecasts;
};
const fetchScenarios = async (
  forecastableModelId: string
): Promise<ScenarioRaw[]> => {
  const scenarios = await fetchHandler(
    `/layers/scenarios.json${
      forecastableModelId ? "?forecastableModelId=" + forecastableModelId : ""
    }`
  );
  return scenarios;
};

export const fetchForecastFeatureResults = async (
  id: string,
  forecastId: number | undefined,
  functionalType: string
): Promise<ForecastFeatureResults> => {
  try {
    if (!forecastId) {
      throw new Error("Forecast ID is undefined");
    }
    const forecastResults = await fetchHandler(
      `/forecast_bulletins/${forecastId}/${functionalType}/${id}.json`
    );
    return forecastResults;
  } catch (error) {
    console.error("Error fetching forecast feature results:", error);
    throw error;
  }
};

export const fetchScenarioFeatureResults = async (
  layerId: string | undefined,
  scenarioIds: number[]
): Promise<ScenarioFeatureResults> => {
  try {
    if (!layerId || scenarioIds.length === 0) {
      throw new Error("Layer ID is undefined or scenario IDs are empty");
    }
    const scenarioResults = await fetchHandler(
      `/layers/${layerId}/feature_threats.json?scenario_id=${scenarioIds.join(
        "+"
      )}&geo=true`
    );
    return scenarioResults;
  } catch (error) {
    console.error("Error fetching scenario feature results:", error);
    throw error;
  }
};
