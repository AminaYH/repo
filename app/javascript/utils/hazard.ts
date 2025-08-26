import moment from "moment";
import { MD5 } from "object-hash";

import type {
  Hazard,
  HazardItem,
  HazardDisplayInterval,
  Forecast,
  ForecastRaw,
  Scenario,
  ScenarioRaw,
  MultiScenario,
  Projection,
  ScenarioWithStation,
} from "../types";

export const formatForecast = (
  forecast: ForecastRaw,
  hazard: Hazard
  // featureResults: ForecastFeatureResults | undefined = undefined
): Forecast => {
  const multiAlternatives = hazard?.forecastAlternatives?.length > 1;
  const formattedLabel = formatForecastLabel(forecast, multiAlternatives);
  return {
    ...forecast,
    label: formattedLabel,
    type: "forecast",
    forecastableModel: hazard,
  };
};

const formatForecastLabel = (
  forecast: ForecastRaw,
  multiAlternatives: boolean
): string => {
  return multiAlternatives
    ? `Prévision ${forecast.forecastAlternative.name} du ${moment(
        forecast.issuedAt
      ).format("DD.MM.YY à HH:mm")}`
    : forecast.name;
};

export const formatScenario = (
  scenario: ScenarioRaw
): Scenario | ScenarioWithStation => {
  const formattedLabel = formatScenarioLabel(scenario);
  return {
    ...scenario,
    label: formattedLabel,
    type: "scenario",
  };
};

const formatScenarioLabel = (scenario: ScenarioRaw): string => {
  return `${scenario.name}`;
};

const hasStation = (
  scenario: Scenario | ScenarioWithStation
): scenario is ScenarioWithStation => {
  return "station" in scenario && scenario.station !== undefined;
};

export const formatMultiScenario = (
  formattedScenarios: (Scenario | ScenarioWithStation)[]
): MultiScenario | undefined => {
  const multiScenarios = formattedScenarios.filter(hasStation);
  if (multiScenarios.length === 0) return;
  const unique = [
    ...new Set(multiScenarios.map((scenario) => scenario.station)),
  ];
  if (unique.length <= 1) return;
  return {
    type: "multi-scenario",
    scenarios: multiScenarios,
  };
};

export const formatTimeIntervals = (
  timeIntervals: HazardDisplayInterval[] | undefined
) => {
  if (!timeIntervals) return [];
  const formattedTimeIntervals = [];
  for (let i = 0; i < timeIntervals.length; i++) {
    formattedTimeIntervals.push({
      ...timeIntervals[i],
      id: i,
      checked: true,
      name: formatTimeIntervalName(timeIntervals[i]),
    });
  }
  return [...formattedTimeIntervals, { from: 9999, to: 9999, checked: false }];
};

const formatTimeIntervalName = (
  timeInterval: HazardDisplayInterval
): string => {
  return timeInterval.from < 0
    ? "maintenant"
    : timeInterval.to >= 999
    ? `dans plus de ${timeInterval.from} h`
    : `d'ici ${timeInterval.to} heures`;
};

export const getDefaultProjection = (
  id: string,
  projections: Projection[],
  hazard: Hazard
) => {
  const localStorageProjectionKey = `${id}-projection`;
  const localStorageProjectionKeyhash = `${id}-projections-hash`;
  const hashFromFreshProjections = MD5(projections);
  const localStorageProjectionHash = localStorage.getItem(
    localStorageProjectionKeyhash
  );
  if (localStorageProjectionHash === hashFromFreshProjections) {
    const rawProjectionDataFromStorage = localStorage.getItem(
      localStorageProjectionKey
    );
    const selectedProjectionFromStorage =
      rawProjectionDataFromStorage && JSON.parse(rawProjectionDataFromStorage);

    if (selectedProjectionFromStorage) {
      return selectedProjectionFromStorage;
    }
  } else {
    localStorage.removeItem(localStorageProjectionKey);
    localStorage.setItem(
      localStorageProjectionKeyhash,
      hashFromFreshProjections
    );
  }

  const forecastProjections = projections.filter(
    (projection) => projection.type === "forecast"
  );
  const hasForecast = forecastProjections.length > 0;
  if (hasForecast) {
    const latestForecastId = hazard?.latestBulletinId;
    const latestForecast = (forecastProjections as Forecast[]).find(
      ({ id }) => id === latestForecastId
    );
    if (latestForecast) {
      return latestForecast;
    }
  }
  const scenarioProjections = projections.filter(
    (projection) => projection.type === "scenario"
  );
  const hasScenario = scenarioProjections.length > 0;
  if (hasScenario) {
    return scenarioProjections[0];
  }

  const firstScenario = projections.filter(
    ({ type }) => type === "scenario"
  )[0];
  if (firstScenario) {
    return firstScenario;
  }

  const multiScenarioProjection = projections.filter(
    (projection) => projection.type === "multi-scenario"
  );
  if (multiScenarioProjection.length > 0) {
    const grouppedScenario = Object.groupBy(
      (multiScenarioProjection[0] as MultiScenario).scenarios,
      (scenario) => scenario.station as string
    );
    return {
      type: "multi-scenario",
      scenarios: Object.values(grouppedScenario).map(
        (scenario) => (scenario || [])[0]
      ),
    };
  }

  return projections[0];
};

export const getDefaultHazardId = (
  id: string,
  hazards: HazardItem[]
): number => {
  const rawHazardIdFromLocalStorage = localStorage.getItem(`${id}-hazardId`);
  const hazardIdFromLocalStorage = rawHazardIdFromLocalStorage
    ? parseInt(rawHazardIdFromLocalStorage)
    : null;
  const hazardId =
    hazardIdFromLocalStorage ||
    hazards.find((hazard) => hazard.name === "Crue")?.id ||
    hazards[0].id;
  return hazardId;
};
