import React, { useEffect, useState, useTransition, useMemo } from "react";
import { useMapStore, useSelectionStore } from "../../store";
import axios from "axios";
import useCurrentUser from "../Users/CurrentUser";
import Select from "react-select";

import { SidePanel } from "../Panel";
import { Title } from "../Text";
import { Loader } from "../Loader";

import type { LegendTreeNode } from "../../types";

import SearchInput from "./SearchInput";
export interface SimpleFeatureModel {
  id: number;
  layerId: string;
  label: string;
}

export interface FilterableFeatures {
  count: number;
  data: SimpleFeatureModel[];
}

export interface FeaturesFilter {
  name: string;
  choices: object;
}

const customStyles = {
  container: (provided) => ({ ...provided, marginTop: "-20px" }),
  control: (provided) => ({ ...provided, marginRight: "10px" }),
  valueContainer: (provided) => ({
    ...provided,
    // textOverflow: "ellipsis",
    maxWidth: "260px",
    minWidth: "250px",
    whiteSpace: "nowrap",
    overflow: "hidden",
    display: "initial",
  }),
  multiValue: (provided) => ({ ...provided, display: "inline-flex" }),
};

const StakeSelector = ({
  selectedCategory,
  setSelectedCategory,
  isMulti,
  setIsMulti,
}: {
  selectedCategory?: LegendTreeNode | undefined;
  setSelectedCategory?: (category: LegendTreeNode | undefined) => void;
  isMulti: boolean;
  setIsMulti: (isMulti: boolean) => void;
}) => {
  const setSelected = useSelectionStore((state) => state.setSelected);
  const selectedStakes = useSelectionStore((state) => state.selectedStakes);
  const setSelectedStakes = useSelectionStore(
    (state) => state.setSelectedStakes
  );
  const setSelecteStakesFiltered = useSelectionStore(
    (state) => state.setSelectedStakesFiltered
  );
  const setEditingStakes = useSelectionStore((state) => state.setEditingStakes);
  const setHoveredStakes = useSelectionStore((state) => state.setHoveredStakes);
  const mapMode = useMapStore((state) => state.mapMode);

  const [features, setFeatures] = useState<FilterableFeatures | undefined>();
  const [featureState, setFeatureState] = useState<boolean[]>([]);
  const [filters, setFilters] = useState<FeaturesFilter[]>();
  const currentUser = useCurrentUser();
  const [searchTerm, setSearchTerm] = useState("");
  const [filteredFeatures, setFilteredFeatures] = useState(
    features?.data ?? []
  );
  const [isPending, startTransition] = useTransition();

  useEffect(() => {
    if (!features) return;
    setFilteredFeatures(features?.data);
  }, [features]);

  const handleInputSearchChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    const value = e.target.value;
    if (!value) {
      clearSearch();
      return;
    }
    startTransition(() => {
      const filtered = features?.data?.filter((f) =>
        f.label.toLowerCase().includes(value.toLowerCase())
      );
      setFilteredFeatures(filtered ?? []);
      setSearchTerm(value);
    });
  };
  const clearSearch = () => {
    setSearchTerm("");
    setFilteredFeatures(features?.data || []);
  };

  const handleOnClose = () => {
    if (setSelectedCategory) {
      setSelectedCategory(undefined);
    }
    setFeatures(undefined);
    setFilters([]);
    setFeatureState([]);

    setIsMulti(false);
    setSelectedStakes([]);
    setSelecteStakesFiltered([]);
  };

  const baseLayer = (ft: { layerId: string } | undefined = undefined) => {
    if (selectedCategory?.filter) return selectedCategory.parent;
    if (ft && isMulti) return { id: ft.layerId };
    return selectedCategory;
  };
  useEffect(() => {
    if (!selectedCategory || isMulti) {
      return;
    }

    loadFilters();
  }, [selectedCategory]);

  useEffect(() => {
    if (!selectedCategory || isMulti) {
      return;
    }

    loadFeatures();
  }, [filters]);

  useEffect(() => {
    // only for multi-selection
    if (!selectedStakes || !selectedStakes.length || !isMulti) {
      return;
    }
    const feats = selectedStakes;
    const filters = {};

    selectedStakes.forEach(
      (selectedStake) => (filters[selectedStake.layerName] = true)
    );
    setFilters([{ name: "filter", choices: filters }]);
    setFeatures({
      count: feats.length,
      data: feats.map((f) => {
        return { id: f.id, layerId: f.layerId, label: f.label };
      }),
    });
    if (!featureState || feats.length !== featureState.length)
      setFeatureState(
        feats.map(() => {
          return true;
        })
      );
  }, [selectedStakes, isMulti]);

  const loadFeatures = () => {
    setFeatures(undefined);
    setFeatureState([]);
    setSelecteStakesFiltered([]);

    let url = `/layers/${baseLayer()?.id}/features.json`;
    if (filters)
      url +=
        "?" +
        filters
          .filter(
            (f) =>
              [0, Object.entries(f.choices).length].indexOf(
                Object.entries(f.choices).filter((k) => k[1]).length
              ) == -1
          ) // Not all or none checked
          .map((f) =>
            Object.entries(f.choices)
              .filter((k) => k[1])
              .map((k) => f.name + "[]=" + k[0])
              .join("&")
          )
          .join("&");

    axios.get(url).then(({ data }) => {
      setFeatures(data);
      const states: boolean[] = [];
      data.data.map(() => states.push(false));
      setFeatureState(states);
    });
  };

  const loadFilters = () => {
    return axios
      .get(`/layers/${baseLayer()?.id}/features_filters.json`)
      .then(({ data }) => {
        if (selectedCategory?.filter)
          for (const c in data[0].choices)
            data[0].choices[c] = selectedCategory.filter.indexOf(c) > 0;
        setFilters(data);
      });
  };

  const openFeature = (feature, e) => {
    e.stopPropagation();
    return axios
      .get(`/layers/${baseLayer(feature)?.id}/features/${feature.id}.json`, {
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

  const checkAll = (check) => {
    for (const i in featureState) featureState[i] = check;
    setFeatureState([...featureState]);
    if (features && features.data) {
      setSelecteStakesFiltered(
        check ? features.data.filter((s, idx) => featureState[idx]) : []
      );
    }
  };

  return (
    <SidePanel open={!!(selectedCategory || isMulti)} onClose={handleOnClose}>
      <div id="stake-info">
        <Title text={(baseLayer() as LegendTreeNode)?.name || "Selection"} />
        {!isMulti && filters && (
          <div className="advanced-filters">
            {filters.map((f, index) => {
              return (
                <div key={index} className="filter">
                  {Object.keys(f.choices).map((lbl, index) => (
                    <label
                      key={index}
                      className={f.choices[lbl] ? "selected" : ""}
                    >
                      <input
                        type="checkbox"
                        onChange={() => {
                          f.choices[lbl] = !f.choices[lbl];
                          setFilters([...filters]);
                        }}
                        checked={f.choices[lbl]}
                        readOnly
                      />
                      {lbl}&nbsp;
                    </label>
                  ))}
                </div>
              );
            })}
          </div>
        )}
        {isMulti && selectedStakes && filters && filters[0] && (
          <Select
            isMulti
            isClearable={false}
            isSearchable={false}
            defaultValue={Object.entries(filters[0].choices)
              .filter((c) => c[1])
              .map((c) => {
                return { value: c[0], label: c[0] };
              })}
            name="triggers"
            options={Object.entries(filters[0].choices).map((c) => {
              return { value: c[0], label: c[0] };
            })}
            onChange={(newTriggers) => {
              for (const k in filters[0].choices)
                filters[0].choices[k] =
                  newTriggers.map((l) => l.label).indexOf(k) >= 0;
              setFilters([...filters]);
              const states: boolean[] = [];

              for (const k of selectedStakes) {
                const sel =
                  newTriggers.map((l) => l.label).indexOf(k.layerName) >= 0;
                states.push(sel);
              }
              setFeatureState(states);
              setSelecteStakesFiltered(
                selectedStakes.filter((s, idx) => states[idx])
              );
            }}
            styles={customStyles}
            closeMenuOnSelect={false}
            hideSelectedOptions={false}
          ></Select>
        )}

        {features && (
          <>
            <label>
              {!isMulti && (
                <input
                  type="checkbox"
                  onClick={(e: React.MouseEvent<HTMLInputElement>) => {
                    const target = e.target as HTMLInputElement;
                    checkAll(target.checked);
                  }}
                ></input>
              )}
              &nbsp;
              {filteredFeatures
                ? filteredFeatures.length
                : isMulti
                ? featureState.filter((s) => s).length
                : featureState.length}{" "}
              infrastructures
            </label>
            <div className="mb-1">
              <SearchInput
                searchTerm={searchTerm}
                handleInputChange={handleInputSearchChange}
                clearSearch={clearSearch}
              />
            </div>
            {!isPending && (
              <div className="feature-results">
                <table className="table table-striped">
                  <tbody>
                    {filteredFeatures.map((f, idx) => (
                      <tr
                        key={f.id}
                        onClick={() => {
                          featureState[idx] = !featureState[idx];
                          setFeatureState([...featureState]);
                          setSelecteStakesFiltered(
                            features.data.filter((s, idx) => featureState[idx])
                          );
                        }}
                        onMouseEnter={() => {
                          setHoveredStakes([
                            {
                              id: f.id,
                              layerId: baseLayer(f)?.id as string,
                            },
                          ]);
                        }}
                        onMouseLeave={() => {
                          setHoveredStakes([]);
                        }}
                      >
                        <td>
                          <input
                            type="checkbox"
                            checked={featureState[idx]}
                            readOnly
                          ></input>
                        </td>
                        <td
                          className="clickable-row"
                          onClick={(e) => openFeature(f, e)}
                        >
                          {f.label}
                          {<i className="fas fa-arrow-right hint-view"></i>}
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}
          </>
        )}
        {features === undefined && (
          <div className="searching-features">
            <Loader />
          </div>
        )}

        <div className="feature-actions">
          {currentUser?.isAdmin &&
            featureState.some((a) => a) &&
            mapMode === "default" && (
              <>
                <div
                  className="feature-action"
                  onClick={() => {
                    setEditingStakes(
                      (
                        features?.data.filter((f, idx) => featureState[idx]) ||
                        []
                      ).map(({ id, layerId }) => [layerId, id])
                    );
                  }}
                >
                  <h3>
                    <i className="fas fa-edit"></i>Éditer les infrastructures
                    sélectionnées
                  </h3>
                </div>
              </>
            )}
        </div>
      </div>
    </SidePanel>
  );
};
export default StakeSelector;
