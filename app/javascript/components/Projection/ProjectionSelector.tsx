import React, { useEffect, useState, useMemo } from "react";
import { createPortal } from "react-dom";
import { useProjectionStore } from "../../store";

import ForecastBulletinListItem from "./ForecastBulletinListItem";
import ScenarioListItem from "./ScenarioListItem";
import StationListItem from "./StationListItem";

import { Loader } from "../Loader";

import { getDefaultProjection } from "../../utils";

import type {
  Hazard,
  Projection,
  Scenario,
  Forecast,
  MultiScenario,
  ScenarioWithStation,
} from "../../types";
import { Tabs } from "../Tabs";

type GrouppedScenario = Record<string, ScenarioWithStation[]>;

const ProjectionSelector = ({
  mapId,
  hazard,
  loading,
  projections,
}: {
  mapId: string;
  hazard: Hazard | undefined;
  loading: boolean;
  projections: Projection[] | undefined;
}) => {
  const selectedProjection = useProjectionStore(
    (state) => state.selectedProjection
  );
  const setSelectedProjection = useProjectionStore(
    (state) => state.setSelectedProjection
  );

  const forecasts = useMemo(
    () =>
      projections?.filter((projection) => projection.type === "forecast") as
        | Forecast[]
        | undefined,
    [projections]
  );

  const scenarios = useMemo(
    () =>
      projections?.filter((projection) => projection.type === "scenario") as
        | Scenario[]
        | undefined,
    [projections]
  );

  const multiScenario = useMemo(
    () =>
      projections?.find((projection) => projection.type === "multi-scenario"),
    [projections]
  );

  const isMultiScenarioContext = useMemo(
    () => multiScenario !== undefined,
    [multiScenario]
  );

  const [type, setType] = useState<"scenario" | "forecast">("forecast");
  const [grouppedScenarioByStation, setGrouppedScenarioByStation] = useState<
    GrouppedScenario | undefined
  >();
  const [savedLastMultiScenario, setSavedLastMultiScenario] = useState<
    MultiScenario | undefined
  >();
  const [multiCommon, setMultiCommon] = useState<string[]>();

  const setOptionType = (type: "scenario" | "forecast") => {
    // In the case we switch from forecast to scenario, and we are in a multi-scenario context,
    // we need to set the last multi scenario.
    if (
      type === "scenario" &&
      isMultiScenarioContext &&
      grouppedScenarioByStation
    ) {
      if (savedLastMultiScenario) {
        handleChangeProjection(savedLastMultiScenario);
      } else {
        const defaultScenariosPerStation = Object.values(
          grouppedScenarioByStation
        ).map((scenario) => scenario[0]);
        handleChangeProjection({
          type: "multi-scenario",
          scenarios: defaultScenariosPerStation,
        });
      }
    }
    setType(type);
  };

  const getCommonValues = (arrays: number[][]): string[] => {
    if (arrays.length === 0) return [];
    const common = arrays.reduce((common, current) => {
      return common.filter((value) => current.includes(value));
    });
    return common.map((value) => value.toString());
  };

  useEffect(() => {
    if (!multiScenario) return;
    // Grouping the scenarios by station
    const scenarios = multiScenario.scenarios;
    const newGrouppedScenarioByStation: GrouppedScenario = Object.groupBy(
      scenarios,
      (scenario) => scenario.station
    ) as GrouppedScenario;

    setGrouppedScenarioByStation(newGrouppedScenarioByStation);

    // Getting the common heights for each station
    const vectors = Object.values(newGrouppedScenarioByStation).map(
      (scenarii) => scenarii.map((scenario) => scenario.height)
    );
    const commonElements = getCommonValues(vectors);
    setMultiCommon(commonElements);
  }, [multiScenario]);

  const setCommons = (event: React.ChangeEvent<HTMLSelectElement>) => {
    const value = event.currentTarget.value;
    event.currentTarget.value = "";
    event.currentTarget.blur();

    if (value === "empty") {
      const newProjection = {
        ...(selectedProjection as MultiScenario),
      };
      newProjection.scenarios = [];
      setSavedLastMultiScenario(newProjection);
      handleChangeProjection(newProjection);
      return;
    }

    const targetHeight = parseFloat(value);

    if (targetHeight < 0) return;
    const newProjection = {
      ...(selectedProjection as MultiScenario),
    };
    const newScenarios = newProjection.scenarios.map((scenario) => {
      const newScenario = grouppedScenarioByStation?.[
        scenario.station as string
      ].find((sc) => sc.height === targetHeight);
      if (newScenario) {
        return newScenario;
      }

      return scenario;
    });
    newProjection.scenarios = newScenarios;
    setSavedLastMultiScenario(newProjection);
    handleChangeProjection(newProjection);
  };

  const handleChangeMultiScenarioSelect = (
    event: React.ChangeEvent<HTMLSelectElement>,
    station: string
  ) => {
    const newProjection = {
      ...(selectedProjection as MultiScenario),
    };

    const selectedScenarioId = parseInt(event.target.value, 10);
    if (!selectedScenarioId) {
      newProjection.scenarios = newProjection.scenarios.filter(
        (scenario) => scenario.station !== station
      );
    } else {
      const selectedScenario = grouppedScenarioByStation?.[station].find(
        (scenario) => scenario.id === selectedScenarioId
      ) as ScenarioWithStation;
      const isStationAlreadyHasScenario = newProjection.scenarios.some(
        (scenario) => scenario.station === station
      );
      if (isStationAlreadyHasScenario) {
        newProjection.scenarios = newProjection.scenarios.map((scenario) => {
          if (scenario.station === station) {
            return selectedScenario;
          }
          return scenario;
        });
      } else {
        newProjection.scenarios.push(selectedScenario);
      }
    }
    setSavedLastMultiScenario(newProjection);
    handleChangeProjection(newProjection);
  };

  const handleChangeProjection = (newProjection: Projection) => {
    localStorage.setItem(`${mapId}-projection`, JSON.stringify(newProjection));
    setSelectedProjection(newProjection);
  };

  //Apply projection from local storage
  useEffect(() => {
    if (!hazard) {
      return;
    }
    if (!projections) {
      setSelectedProjection(undefined);
      return;
    }
    const localStorageProjectionKey = `${mapId}-projection`;
    try {
      const defaultProjection = getDefaultProjection(
        mapId,
        projections,
        hazard
      );
      setSelectedProjection(defaultProjection);
      setType(defaultProjection?.type === "forecast" ? "forecast" : "scenario");
      if (defaultProjection?.type === "multi-scenario") {
        setSavedLastMultiScenario(defaultProjection);
      }
    } catch (error) {
      console.error("Error setting selected projection", error);
      if (projections.length) {
        localStorage.removeItem(localStorageProjectionKey);
      }
    }
  }, [hazard, projections]);

  const getIconFromProjectionType = (
    selectedProjectionType: string | undefined
  ) => {
    if (selectedProjectionType === "forecast")
      return <i className="menu-icon fas fa-chart-line"></i>;
    return <i className="menu-icon fas fa-list"></i>;
  };

  const container = document.getElementById("forecast-selector");
  if (container)
    return createPortal(
      <>
        <div
          className={`forecast-selector ${
            selectedProjection ? "actionable" : ""
          }`}
        >
          {selectedProjection ? (
            <div>
              <a
                data-bs-toggle="dropdown"
                role="button"
                aria-haspopup="true"
                aria-expanded="false"
              >
                <div className="forecast-label">
                  {getIconFromProjectionType(selectedProjection?.type)}
                  <span
                    className={`forecast-title${
                      selectedProjection.type === "multi-scenario"
                        ? " multi"
                        : ""
                    }`}
                  >
                    {selectedProjection.type === "multi-scenario"
                      ? selectedProjection.scenarios
                          .map((scenario) =>
                            scenario.label.replace("Référence ", "")
                          )
                          .join(", ")
                      : selectedProjection.label}
                  </span>
                  <i className="float-end menu-icon fas fa-long-arrow-alt-down"></i>
                </div>
              </a>
              <div className="dropdown-menu forecast-menu-container">
                <div className="forecast-menu">
                  <Tabs
                    tabs={[
                      {
                        label: "Prévision",
                        content: (
                          <ul>
                            {forecasts?.map((forcecast) => (
                              <ForecastBulletinListItem
                                key={forcecast.id}
                                isSelected={
                                  (selectedProjection as Forecast).id ===
                                  forcecast.id
                                }
                                onClick={() =>
                                  handleChangeProjection(forcecast)
                                }
                                label={forcecast.label}
                              />
                            ))}
                          </ul>
                        ),
                      },
                      {
                        label: "Scénario",
                        content: !multiScenario ? (
                          <ul>
                            {scenarios?.map((scenario) => (
                              <ScenarioListItem
                                key={scenario.id}
                                isSelected={
                                  (selectedProjection as Scenario).id ===
                                  scenario.id
                                }
                                onClick={() => handleChangeProjection(scenario)}
                                label={scenario.label}
                              />
                            ))}
                          </ul>
                        ) : (
                          <ul>
                            {isMultiScenarioContext && (
                              <select
                                className="form-control-sm multi-common"
                                onChange={setCommons}
                              >
                                <option value="">Mettre tous à ...</option>
                                <option value="empty">Pas de référence</option>
                                {multiCommon?.map((common) => (
                                  <option key={common} value={common}>
                                    {common}m
                                  </option>
                                ))}
                              </select>
                            )}
                            {multiScenario &&
                              grouppedScenarioByStation &&
                              Object.keys(grouppedScenarioByStation).map(
                                (station) => {
                                  const selectedScenarioId = (
                                    selectedProjection as MultiScenario
                                  )?.scenarios?.find(
                                    ({ station: s }) => s === station
                                  )?.id;

                                  return (
                                    <StationListItem
                                      key={station}
                                      selectedScenarioId={selectedScenarioId}
                                      scenarios={
                                        grouppedScenarioByStation[station]
                                      }
                                      onChange={(e) => {
                                        handleChangeMultiScenarioSelect(
                                          e,
                                          station
                                        );
                                      }}
                                      label={station}
                                    />
                                  );
                                }
                              )}
                          </ul>
                        ),
                      },
                    ]}
                    selectedIndex={type === "forecast" ? 0 : 1}
                    onTabChange={(index) => {
                      setOptionType(index === 0 ? "forecast" : "scenario");
                    }}
                  />
                </div>
              </div>
            </div>
          ) : loading ? (
            <div className="forecast-label">
              <div className="forecast-label-loader">
                <Loader />
              </div>
              <div className="forecast-label-loading-text">
                Chargement des prévisions en cours...
              </div>
            </div>
          ) : (
            <></>
          )}
        </div>
      </>,
      container
    );
  return <></>;
};
export default ProjectionSelector;
