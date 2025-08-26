import React, { useState, useEffect, useRef } from "react";
import { useSelectionStore } from "../../store";
import axios from "axios";
import { Impacts } from "./Impacts";
import { ImpactsLength } from "./ImpactsLength";

import type {
  MapLayer,
  MapLayerMapBox,
  Selection,
  Threats,
  PopulationImpact,
} from "../../types";
import {
  compactThreats,
  calcPopulation,
  sortImpacts,
  runLimitedParallelTask,
} from "../../utils";
import { ImpactPopulations } from "./ImpactPopulations";

const Threats = ({
  stakeLayers,
  legendFilters,
  scenarioId,
  setSelected,
  updateCount,
  setLoading,
}: {
  stakeLayers: (MapLayer | MapLayerMapBox)[] | undefined;
  legendFilters: number[];
  scenarioId: string;
  setSelected: (selected: Selection) => void;
  updateCount: (count: number) => void;
  setLoading: (loading: boolean) => void;
}) => {
  const setHoveredStakes = useSelectionStore((state) => state.setHoveredStakes);
  const [threats, setThreats] = useState<Threats>({});
  const [locationFilter, setLocationFilter] = useState("");
  const [criticalityFilter, setCriticalityFilter] = useState([
    true,
    true,
    true,
    true,
    true,
    true,
  ]);
  const [totalCount, setTotalCount] = useState(0);
  const [summary, setSummary] = useState<PopulationImpact>();
  const abortController = useRef(new AbortController());

  const loadDetails = async () => {
    if (!stakeLayers) {
      return;
    }
    if (!scenarioId) {
      updateCount(0);
      setTotalCount(0);
      return;
    }
    const tasks = stakeLayers.map((s) => async () => {
      if (!threats[scenarioId]) {
        threats[scenarioId] = {};
        updateCount(0);
      }
      if (!threats[scenarioId]?.[s.id]) {
        try {
          const response = await axios.get(
            `/layers/` +
              s.id +
              `/feature_threats.json?scenario_id=` +
              scenarioId,
            { signal: abortController.current.signal }
          );
          const results = response.data.map((r) => {
            if (r.impact && Array.isArray(r.impact)) {
              if (s["type"] === "fill") r.impact = { areas: r.impact };
              else if (s["type"] === "line") r.impact = { lengths: r.impact };
            }
            return r;
          });
          const compactResuls = compactThreats(results);
          threats[scenarioId][s.id] = compactResuls.sort(sortImpacts);
        } catch (err) {
          if (err.code === "ERR_CANCELED") return;
          console.warn(err);
          threats[scenarioId][s.id] = [];
        }
      }
      const count = Object.values(threats[scenarioId]).flat().length;
      setThreats({ ...threats });
      updateCount(count);
      setTotalCount(stakeLayers.length);
    });
    await runLimitedParallelTask(tasks, 5);
  };

  useEffect(() => {
    setPopulationSummary(threats);
  }, [locationFilter, criticalityFilter, threats, scenarioId]);

  const setPopulationSummary = (threats) => {
    if (!threats || !threats[scenarioId]) return;

    setSummary(
      Object.values(threats[scenarioId])
        .map((layer_threats) => filteredThreats(layer_threats))
        .flat()
        .filter((a) => a.impact.population)
        .reduce(calcPopulation, {
          population: 0,
          children: 0,
          elders: 0,
        })
    );
  };

  const openFeature = (threat, layer_id) => {
    if (setSelected && threat)
      return axios
        .get(`/layers/${layer_id}/features/${threat.id}.json`, {
          headers: {
            "Cache-Control": "no-cache",
            Pragma: "no-cache",
            Expires: "0",
          },
        })
        .then(({ data }) => {
          setSelected(data);
        });
  };

  useEffect(() => {
    let isCurrent = true;
    const fetchThreats = async () => {
      if (abortController.current) {
        abortController.current.abort();
        updateCount(0);
      }
      if (!stakeLayers) return;

      abortController.current = new AbortController();
      setLoading(true);
      await loadDetails();
      if (!isCurrent) return;
      setLoading(false);
    };

    fetchThreats();

    return () => {
      isCurrent = false;
      abortController.current?.abort();
    };
  }, [stakeLayers, scenarioId]);

  useEffect(() => {
    return () => {
      abortController.current.abort();
      updateCount(0);
    };
  }, []);

  const groupCount = (p, c) => {
    const name = c;
    if (!p.hasOwnProperty(name)) {
      p[name] = 0;
    }
    p[name]++;
    return p;
  };

  const legendFilteredThreats = (scenarioId, legend) => {
    return Object.fromEntries(
      Object.entries(threats[scenarioId]).filter(
        ([k]) => legend?.indexOf(parseInt(k)) < 0
      )
    );
  };

  const filteredThreats = (threatsList) => {
    if (!threatsList) return [];
    return threatsList
      ?.filter(
        (threat) =>
          !locationFilter ||
          locationFilter === threat.commune ||
          locationFilter === threat.nomCom
      )
      ?.filter((threat) => criticalityFilter[threat.criticality || 0]);
  };

  return (
    <div className="card">
      <div className="card-body">
        <div className="filters">
          {threats[scenarioId] && (
            <select
              className="form-control"
              onChange={(e) => setLocationFilter(e.currentTarget.value)}
              value={locationFilter}
            >
              <option value="">
                Toutes communes (
                {
                  Object.values(
                    legendFilteredThreats(scenarioId, legendFilters)
                  ).flat().length
                }
                )
              </option>
              {Object.entries(
                Object.values(legendFilteredThreats(scenarioId, legendFilters))
                  .flat()
                  .map((t) => t.commune || t.nomCom)
                  .sort()
                  .reduce(groupCount, {})
              )
                .filter((gp) => gp[0] && gp[0] != "null")
                .map((gp) => (
                  <option key={gp[0]} value={gp[0]}>
                    {gp[0]} ({gp[1]})
                  </option>
                ))}
            </select>
          )}
          {threats[scenarioId] && (
            <div className="criticality-filters">
              <b>Criticité</b>
              {criticalityFilter.map((c, i) => {
                return (
                  <label key={i}>
                    <input
                      type="checkbox"
                      onClick={() => {
                        criticalityFilter[i] = !criticalityFilter[i];
                        setCriticalityFilter(criticalityFilter.slice());
                      }}
                      defaultChecked={c}
                    />
                    {i > 0 ? i.toString() : "Indéfini"}
                  </label>
                );
              })}
            </div>
          )}
        </div>
        {summary && summary.population > 0 && (
          <ImpactPopulations summary={summary}></ImpactPopulations>
        )}
        {threats[scenarioId] &&
          Object.values(legendFilteredThreats(scenarioId, legendFilters)).flat()
            .length != totalCount && (
            <div className="notice">
              * Certains impacts sont masqués car les enjeux associés sont
              masqués dans la légende
            </div>
          )}
        <div className="accordion accordion-threats" id="accordion">
          {stakeLayers
            ?.filter(
              (stakeLayer) =>
                legendFilters?.indexOf(parseInt(stakeLayer?.id)) < 0
            )
            .map((stakeLayer) => (
              <div
                key={stakeLayer.id}
                className={
                  "card" +
                  (threats[scenarioId] &&
                  threats[scenarioId][stakeLayer.id] &&
                  filteredThreats(threats[scenarioId][stakeLayer.id]).length ===
                    0
                    ? " d-none"
                    : "")
                }
              >
                <div
                  id={`header` + stakeLayer.id}
                  onMouseEnter={() => {
                    setHoveredStakes(
                      (
                        filteredThreats(threats[scenarioId][stakeLayer.id]) ||
                        []
                      ).map((threat) => ({
                        id: threat.id,
                        layerId: stakeLayer.id,
                      }))
                    );
                  }}
                  onMouseLeave={() => {
                    setHoveredStakes([]);
                  }}
                >
                  <h4>
                    <button
                      className="btn btn-link btn-block text-left"
                      type="button"
                      data-bs-toggle="collapse"
                      data-bs-target={`#collapse` + stakeLayer.id}
                      aria-expanded="true"
                      aria-controls={`collapse` + stakeLayer.id}
                    >
                      <img className="inline-icon" src={stakeLayer.icon} />
                      {stakeLayer.name}
                      {threats[scenarioId] !== undefined &&
                      threats[scenarioId][stakeLayer.id] !== undefined ? (
                        "- " +
                        filteredThreats(threats[scenarioId][stakeLayer.id])
                          .length +
                        " impacts"
                      ) : (
                        <div className="spinner-border" role="status">
                          <span className="sr-only">Loading...</span>
                        </div>
                      )}
                    </button>
                  </h4>
                </div>
                <div
                  id={`collapse` + stakeLayer.id}
                  className="collapse multi-collapse"
                  aria-labelledby={`heading` + stakeLayer.id}
                  data-bs-parent="#accordion"
                >
                  <div className="card-body">
                    {scenarioId &&
                      threats[scenarioId] &&
                      threats[scenarioId][stakeLayer.id] &&
                      locationFilter !== undefined &&
                      filteredThreats(threats[scenarioId][stakeLayer.id]).map(
                        (threat, index) => (
                          <div
                            key={`${threat.id}-${index}`}
                            className="card threat"
                            onMouseEnter={() => {
                              setHoveredStakes([
                                {
                                  id: threat.id,
                                  layerId: stakeLayer.id,
                                },
                              ]);
                            }}
                            onMouseLeave={() => {
                              setHoveredStakes([]);
                            }}
                          >
                            <>
                              <div
                                className="card-header"
                                onClick={() =>
                                  openFeature(threat, stakeLayer.id)
                                }
                                onDoubleClick={() =>
                                  openFeature(threat, stakeLayer.id)
                                }
                              >
                                <h6>{threat.label}</h6>
                                <i className="fas fa-arrow-right hint-view"></i>
                              </div>
                              {stakeLayer["type"] == "fill-" && (
                                <div className="card-body">
                                  {threat.impact && (
                                    <div className="impacts">
                                      <i className="fas fa-exclamation-circle"></i>
                                      <span>Hauteur d&apos;eau</span>
                                      <ul>
                                        {threat.impact.map((imp) => (
                                          <li key={imp.h}>
                                            {imp.h}cm:{" "}
                                            {Math.round(imp.area * 100)}%
                                          </li>
                                        ))}
                                      </ul>
                                    </div>
                                  )}
                                </div>
                              )}
                              {stakeLayer["type"] == "fill" && (
                                <div className="card-body">
                                  {threat.impact && (
                                    <Impacts impact={threat.impact}></Impacts>
                                  )}
                                </div>
                              )}
                              {stakeLayer["type"] == "line" && (
                                <div className="card-body">
                                  {threat.impact && (
                                    <ImpactsLength
                                      impact={threat.impact}
                                    ></ImpactsLength>
                                  )}
                                </div>
                              )}
                            </>
                          </div>
                        )
                      )}
                  </div>
                </div>
              </div>
            ))}
        </div>
      </div>
    </div>
  );
};
export default Threats;
