import React, { useState, useEffect, useRef } from "react";
import { useSelectionStore } from "../../store";
import axios from "axios";
import { Impacts } from "./Impacts";
import { ImpactsLength } from "./ImpactsLength";
import Plotly from "plotly.js-dist-min";

import type {
  MapLayer,
  MapLayerMapBox,
  Selection,
  HazardDisplayInterval,
  Stake,
  PopulationImpact,
} from "../../types";
import {
  calcPopulation,
  range,
  runLimitedParallelTask,
  sortImpacts,
} from "../../utils";
import { ImpactPopulations } from "./ImpactPopulations";

const Results = ({
  stakeLayers,
  legendFilters,
  forecastId,
  forecastDate,
  forecastIntervals,
  setSelected,
  updateCount,
  updatedStake,
  setLoading,
}: {
  stakeLayers: (MapLayer | MapLayerMapBox)[] | undefined;
  legendFilters: number[];
  forecastId: string;
  forecastDate: Date;
  forecastIntervals: HazardDisplayInterval[] | undefined;
  setSelected: (selected: Selection) => void;
  updateCount: (count: number) => void;
  updatedStake: Stake | undefined;
  setLoading: (loading: boolean) => void;
}) => {
  const setHoveredStakes = useSelectionStore((state) => state.setHoveredStakes);
  const [results, setResults] = useState<object>({});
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
  const [summary, setSummary] = useState<{
    [key: number]: PopulationImpact;
  }>();
  const [dispForecastIntervals, setDispForecastIntervals] =
    useState<HazardDisplayInterval[]>();
  const abortController = useRef(new AbortController());

  useEffect(() => {
    return setDispForecastIntervals(
      [
        {
          from: undefined,
          to: -1,
          name: "marqués fonctionnels",
          color: "rgb(61 135 35)",
        },
      ].concat(forecastIntervals)
    );
  }, [forecastIntervals]);

  useEffect(() => {
    results[forecastId] = results[forecastId] || {};
    setResults({ ...results });
  }, [forecastId]);

  useEffect(() => {
    const run = async () => {
      if (
        !updatedStake ||
        stakeLayers?.find((layer) => layer.id === updatedStake.layerId)
      )
        return;
      delete results[forecastId][updatedStake.layerId];
      setLoading(true);
      await loadLayerResults(updatedStake.layerId);
      setLoading(false);
    };
    run();
  }, [updatedStake]);

  const loadDetails = async (rows: { id: string }[]) => {
    const tasks = rows.map((row) => async () => {
      await loadLayerResults(row.id);
    });

    await runLimitedParallelTask(tasks, 5);
  };

  const loadLayerResults = async (layerId: string) => {
    if (!results[forecastId]) {
      results[forecastId] = {};
    }

    if (results[forecastId][layerId]) {
      const count = Object.values(results[forecastId]).flat().length;
      updateCount(count);
      setTotalCount(count);
      return;
    }
    if (!results[forecastId][layerId]) {
      try {
        const response = await axios.get(
          `/forecast_bulletins/${forecastId}/layer/${layerId}.json`,
          {
            signal: abortController.current.signal,
          }
        );

        results[forecastId][layerId] = response.data.sort(sortImpacts);
        setResults({ ...results });
        const count = Object.values(results[forecastId])
          .flat()
          .filter(
            (v) => !Array.isArray(v.functional) || v.functional[0] === false
          ).length;
        updateCount(count);
        setTotalCount(count);
      } catch (err) {
        if (err.code === "ERR_CANCELED") return;
        console.warn(err);
        results[forecastId][layerId] = [];
        setResults({ ...results });
      }
    }
  };

  useEffect(() => {
    setPopulationSummary(results);
  }, [locationFilter, criticalityFilter, results]);

  const setPopulationSummary = (results) => {
    if (!results || !results[parseInt(forecastId)] || !dispForecastIntervals)
      return;
    let previous = NaN;
    const summary: { [key: number]: PopulationImpact } = {};
    dispForecastIntervals
      .filter((i) => i?.to < 9999 && i?.from !== undefined)
      .sort((a, b) => a.to - b.to)
      .forEach((interval) => {
        summary[interval.to] = resultsForInterval(interval, false)
          .flat()
          .filter((a) => a.impact.population)
          .reduce(
            calcPopulation,
            (!isNaN(previous) && { ...summary[previous] }) || {
              population: 0,
              children: 0,
              elders: 0,
            }
          );
        previous = interval.to;
      });
    setSummary(summary);
  };

  useEffect(() => {
    if (!forecastDate) return;
    buildPopulationChart();
  }, [summary]);

  const buildPopulationChart = () => {
    const layout = {
      title: "Population impactée",
      hovermode: "x unified",
      plot_bgcolor: "rgba(200, 200, 200, 0.45);",
      paper_bgcolor: "rgba(255, 255, 255, 0.9);",
      font: { color: "#000000", size: 9 },
      showlegend: false,
      xaxis: {
        fixedrange: true,
        range: [
          forecastDate,
          new Date(forecastDate.getTime() + 48 * 3600 * 1000),
        ],
        tickformat: "%d/%m %H:%M",
        linecolor: "#fff",
        tickcolor: "#ddd",
        gridcolor: "#fff",
      },
      yaxis: {
        title: "",
        fixedrange: true,
        linecolor: "#fff",
        tickcolor: "#ddd",
        gridcolor: "#fff",
      },
      margin: { l: 40, r: 10, b: 40, t: 20 },
      height: 170,
    };
    if (summary && Object.keys(summary).length && forecastDate) {
      const xi = range(0, 50, 3);
      const xs = xi.map(
        (x) => new Date(forecastDate.getTime() + x * 3600 * 1000)
      );
      const ys = (what) => {
        return xi.map(
          (x) =>
            summary[Object.keys(summary).find((k) => parseInt(k) >= x) || 0][
              what
            ]
        );
      };
      if (!ys("population")) return;
      const obs = [
        {
          x: xs,
          y: ys("population"),
          mode: "lines",
          name: "personnes",
          line: { width: 3, color: "salmon" },
          hovertemplate: undefined,
          // hovertemplate: "%{x}" + "<extra>%{y} personnes</extra>",
        },
        {
          x: xs,
          y: ys("children"),
          mode: "lines",
          name: "enfants",
          line: { width: 2, color: "blue" },
          hovertemplate: undefined,
          // hovertemplate: "%{x}" + "<extra>%{y} enfants</extra>",
        },
        {
          x: xs,
          y: ys("elders"),
          mode: "lines",
          name: "pers. âgées",
          line: { width: 2, color: "deeppink" },
          hovertemplate: undefined,
          // hovertemplate: "%{x}" + "<extra>%{y} personnes âgées</extra>",
        },
      ];
      Plotly.newPlot("population-impacts-plot", {
        data: obs,
        layout: layout,
      });
    }
  };

  const resultsForInterval = (interval, legendFilter = true) => {
    if (!results || !results[forecastId]) return undefined;
    return Object.entries(results[forecastId])
      .map((key_vals) => {
        const stake = stakeLayers?.find((s) => s.id === key_vals[0]);
        const vals = key_vals[1];
        if (legendFilter && legendFilters?.indexOf(parseInt(stake?.id)) >= 0)
          return [];
        return vals
          .filter(
            (val) =>
              !locationFilter ||
              locationFilter === val.commune ||
              locationFilter === val.nomCom
          )
          .filter((val) => criticalityFilter[val.criticality || 0])
          .filter((val) => {
            if (val.functional instanceof Array) {
              if (val.functional[0] === true)
                return interval.from === undefined;
              else return interval.from === -999;
            }
            return (
              val.functional > interval.from && val.functional <= interval.to
            );
          })
          .map((val) => {
            val["icon"] = stake?.icon;
            return val;
          });
      })
      .flat();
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
    const fetchResults = async () => {
      if (abortController.current) {
        abortController.current.abort();
        updateCount(0);
      }
      if (!forecastId || !stakeLayers) return;

      abortController.current = new AbortController();
      setLoading(true);
      await loadDetails(stakeLayers);
      if (!isCurrent) return;
      setLoading(false);
    };

    fetchResults();

    return () => {
      isCurrent = false;
      abortController.current?.abort();
    };
  }, [stakeLayers, forecastId]);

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

  const legendFilteredResults = (forecastId, legend) => {
    return Object.fromEntries(
      Object.entries(results[forecastId]).filter(
        ([k]) => legend?.indexOf(parseInt(k)) < 0
      )
    );
  };

  return (
    <div className="card">
      <div className="card-body">
        <div
          id="population-impacts-plot"
          className={"no-controls"}
          style={{
            marginTop: 10,
            display:
              summary && summary[999] && summary[999].population > 0
                ? "block"
                : "none",
          }}
        />
        <div className="filters">
          {results[forecastId] && (
            <select
              className="form-control"
              onChange={(e) => setLocationFilter(e.currentTarget.value)}
            >
              <option value="">
                Toutes communes (
                {
                  Object.values(
                    legendFilteredResults(forecastId, legendFilters)
                  ).flat().length
                }
                )
              </option>
              {Object.entries(
                Object.values(legendFilteredResults(forecastId, legendFilters))
                  .flat()
                  .map((t) => t.commune || t.nomCom)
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
          {results[forecastId] && (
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
        {results[forecastId] &&
          Object.values(legendFilteredResults(forecastId, legendFilters)).flat()
            .length != totalCount && (
            <div className="notice">
              * Certains impacts sont masqués car les enjeux associés sont
              masqués dans la légende
            </div>
          )}
        <div
          className="accordion accordion-threats forecast-results"
          id="accordion"
        >
          {dispForecastIntervals &&
            dispForecastIntervals
              .filter((i) => i?.to < 9999)
              .map((interval, index) => {
                const res = resultsForInterval(interval);
                return (
                  <div
                    key={`${interval}-${index}`}
                    className={
                      "card" +
                      (results[forecastId] &&
                      results[forecastId][interval.id] &&
                      res?.length === 0
                        ? " d-none"
                        : "")
                    }
                    style={{ backgroundColor: interval.color }}
                  >
                    <div
                      id={`header` + interval.from}
                      onMouseEnter={() => {
                        setHoveredStakes(
                          (res || []).map((result) => ({
                            id: result.id,
                            layerId: result.layerId,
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
                          data-bs-target={`#collapse` + interval.from}
                          aria-expanded="true"
                          aria-controls={`collapse` + interval.from}
                          style={{
                            color: interval.from < 0 ? "white" : "black",
                          }}
                        >
                          {interval.name}
                          {results[forecastId] !== undefined &&
                          res !== undefined ? (
                            " - " + res.length + " impacts"
                          ) : (
                            <div className="spinner-border" role="status">
                              <span className="sr-only">Loading...</span>
                            </div>
                          )}
                        </button>
                      </h4>
                    </div>
                    <div
                      id={`collapse` + interval.from}
                      className="collapse multi-collapse"
                      aria-labelledby={`heading` + interval.id}
                      data-bs-parent="#accordion"
                    >
                      <div className="card-body">
                        {summary &&
                          summary[interval.to] &&
                          summary[interval.to].population > 0 && (
                            <ImpactPopulations
                              summary={summary[interval.to]}
                            ></ImpactPopulations>
                          )}
                        {forecastId &&
                          results[forecastId] &&
                          res !== undefined &&
                          res.map((result, index) => (
                            <div
                              key={`${result.id}-${index}`}
                              className="card threat"
                              onMouseEnter={() => {
                                setHoveredStakes([
                                  {
                                    id: result.id,
                                    layerId: result.layerId,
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
                                    openFeature(result, result.layerId)
                                  }
                                >
                                  <img
                                    className="inline-icon"
                                    src={`/layers/${result.layerId}/icon.svg`}
                                  />
                                  <h6>{result.label}</h6>
                                  <i className="fas fa-arrow-right hint-view"></i>
                                </div>
                                <div className="card-body">
                                  {result.functional instanceof Array &&
                                  result.functional.length >= 4 ? (
                                    <div className="remark">
                                      Marqué{" "}
                                      <b>
                                        {result.functional[0]
                                          ? "fonctionnel"
                                          : "dysfonctionnel"}
                                      </b>{" "}
                                      par {result.functional[2]} le{" "}
                                      {result.functional[3]}
                                    </div>
                                  ) : (
                                    <>
                                      {result.impact &&
                                        !result.impact.lengths && (
                                          <Impacts
                                            impact={result.impact}
                                          ></Impacts>
                                        )}
                                      {result.impact &&
                                        result.impact.lengths && (
                                          <ImpactsLength
                                            impact={result.impact}
                                          ></ImpactsLength>
                                        )}
                                    </>
                                  )}
                                </div>
                              </>
                            </div>
                          ))}
                      </div>
                    </div>
                  </div>
                );
              })}
        </div>
      </div>
    </div>
  );
};
export default Results;
