import React, {
  useEffect,
  useState,
  useMemo,
  useRef,
  useLayoutEffect,
} from "react";
import { useProjectionStore } from "../../store";
import HazardLegend from "./HazardLegend";
import { LegendEntry } from "./LegendEntry";
import { saveLegendToLocalStorage } from "../../utils";
import {
  carIcon,
  shelterIcon,
  assetIcon,
  imageIcon,
} from "../../../assets/images/icons";

import { Markers } from "./Markers";
import type {
  LegendTreeNode,
  Hazard,
  HazardItem,
  HazardDisplayInterval,
  MapMarkerType,
} from "../../types";
import { Tooltip } from "../Tooltip";

const Legend = ({
  mapId,
  hazards,
  hazard,
  legendTree,
  show,
  timeIntervals,
  mapMarkerAbstraction,
  showResourcesOnMap,
  onChange,
  onSelectCategory,
  onChangeShowHazardTooltip,
  onChangeHazardTime,
  onChangeTimeIntervals,
  onClose,
  onChangeResourceMarkerVisibility,
}: {
  mapId: string;
  hazards: HazardItem[] | undefined;
  hazard: Hazard | undefined;
  legendTree: LegendTreeNode[];
  show: boolean;
  timeIntervals: HazardDisplayInterval[];
  mapMarkerAbstraction: Record<MapMarkerType, boolean>;
  showResourcesOnMap: boolean | undefined;

  onChange: (newLegend: LegendTreeNode[]) => void;
  onSelectCategory: (category: LegendTreeNode) => void;
  onChangeShowHazardTooltip: (show: boolean) => void;
  onChangeHazardTime: (value: number) => void;
  onChangeTimeIntervals: (timeIntervals: HazardDisplayInterval) => void;
  onClose: () => void;
  onChangeResourceMarkerVisibility: (
    markerType: MapMarkerType,
    visible: boolean
  ) => void;
}) => {
  const [legendLayers, setLegendLayers] =
    useState<LegendTreeNode[]>(legendTree);
  const [showAll, setShowAll] = useState(true);
  const [showAllMarker, setShowAllMarker] = useState(true);
  const [isEnjeuxCollapsed, setIsEnjeuxCollapsed] = useState(true);
  const [isTempsCollapsed, setIsTempsCollapsed] = useState(true);
  const [isResourceCollapsed, setIsResourceCollapsed] = useState(true);
  const containerRef = useRef<HTMLDivElement>(null);

  const priorities = {
    ressource: 1,
    enjeux: 2,
    temps: 3,
  };

  const handleToggle = (section: "enjeux" | "ressource" | "temps") => {
    const newState = {
      enjeux: isEnjeuxCollapsed,
      ressource: isResourceCollapsed,
      temps: isTempsCollapsed,
    };

    newState[section] = !newState[section];

    setIsEnjeuxCollapsed(newState.enjeux);
    setIsResourceCollapsed(newState.ressource);
    setIsTempsCollapsed(newState.temps);

    const applyRecursiveCollapse = () => {
      const container = containerRef.current;
      if (!container) return;

      if (container.scrollHeight > container.clientHeight + 10) {
        const collapsible = Object.entries(newState)
          .filter(([key, isCollapsed]) => !isCollapsed && key !== section)
          .sort((a, b) => priorities[a[0]] - priorities[b[0]]);

        if (collapsible.length > 0) {
          const [keyToCollapse] = collapsible[0];
          newState[keyToCollapse as keyof typeof newState] = true;

          setIsEnjeuxCollapsed(newState.enjeux);
          setIsResourceCollapsed(newState.ressource);
          setIsTempsCollapsed(newState.temps);

          setTimeout(applyRecursiveCollapse, 50);
        }
      }
    };

    setTimeout(applyRecursiveCollapse, 50);
  };
  const selectedProjection = useProjectionStore(
    (state) => state.selectedProjection
  );

  const showLegendTime = useMemo(() => {
    return (
      selectedProjection?.type === "forecast" &&
      hazard?.displayIntervals &&
      hazard?.displayIntervals?.length > 0
    );
  }, [selectedProjection, hazard]);

  useLayoutEffect(() => {
    const container = containerRef.current;
    if (!container) return;
    setIsResourceCollapsed(true);
    setIsEnjeuxCollapsed(true);
    setIsTempsCollapsed(true);

    const setters: Record<
      string,
      React.Dispatch<React.SetStateAction<boolean>>
    > = {
      ressource: setIsResourceCollapsed,
      enjeux: setIsEnjeuxCollapsed,
      temps: setIsTempsCollapsed,
    };

    const h = window.innerHeight;
    let startKeys: string[] = [];

    if (h > 1024) {
      startKeys = ["ressource", "enjeux", "temps"];
    } else if (h > 600) {
      startKeys = ["enjeux", "temps"];
    } else {
      startKeys = [];
    }
    const allKeys = ["ressource", "enjeux", "temps"];

    const keysByPriority = allKeys.sort(
      (a, b) => priorities[b] - priorities[a]
    );
    let currentIndex = 0;
    const tryOpenNextSection = () => {
      if (currentIndex >= keysByPriority.length) return;
      const key = keysByPriority[currentIndex];
      setters[key](false);
      requestAnimationFrame(() => {
        setTimeout(() => {
          if (container.scrollHeight > container.clientHeight + 10) {
            setters[key](true);
          }
          currentIndex++;
          tryOpenNextSection();
        }, 120);
      });
    };

    requestAnimationFrame(() => {
      tryOpenNextSection();
    });
  }, [showLegendTime]);

  const getAllsiblings = (layer) => {
    if (layer.parent) return layer.parent.children;
    return legendLayers;
  };

  const applyVisibilityToParent = (layer) => {
    if (!layer) return;

    const visibilityState = layer.visibilityState;

    if (layer.parent) {
      const all = getAllsiblings(layer).every(
        (s) => s.visibilityState === visibilityState
      );
      layer.parent.visibilityState = all ? visibilityState : 2;
      applyVisibilityToParent(layer.parent);
    }
  };

  const applyVisibilityToChildren = (layer) => {
    layer.children?.forEach((child) => {
      child.visibilityState = layer.visibilityState;
      applyVisibilityToChildren(child);
    });
  };

  const onChangeLegend = (layer) => {
    applyVisibilityToParent(layer);
    applyVisibilityToChildren(layer);
    const newLegendLayers = [...legendLayers];
    setLegendLayers(newLegendLayers);
    saveLegendToLocalStorage(mapId, newLegendLayers);
    onChange(newLegendLayers);
  };

  const handleShowAll = () => {
    const newShowAll = !showAll;
    for (const l of legendLayers) {
      l.visibilityState = newShowAll ? 1 : 0;
      onChangeLegend(l);
    }
    setShowAll(newShowAll);
  };

  useEffect(() => {
    const numberOfMainLevelLayers = legendLayers.length;
    let countShowMainLevelVisibilityStates = 0;
    let countHideMainLevelVisibilityStates = 0;
    for (const l of legendLayers) {
      if (l.visibilityState === 1) {
        countShowMainLevelVisibilityStates += 1;
      } else if (l.visibilityState === 0) {
        countHideMainLevelVisibilityStates += 1;
      }
    }

    if (countShowMainLevelVisibilityStates === numberOfMainLevelLayers) {
      setShowAll(true);
    } else if (countHideMainLevelVisibilityStates === numberOfMainLevelLayers) {
      setShowAll(false);
    }
  }, [legendLayers]);
  const markers = [
    { key: "vehicles", label: "Véhicules", icon: carIcon },
    { key: "assets", label: "Assets", icon: assetIcon },
    { key: "shelters", label: "Shelters", icon: shelterIcon },
    { key: "placemark", label: "Images", icon: imageIcon },
  ];
  const [markerVisibility, setMarkerVisibility] = useState<
    Record<string, boolean>
  >(() => {
    const initialState: Record<string, boolean> = {};
    markers.forEach(({ key }) => {
      initialState[key] = mapMarkerAbstraction[key] ?? true;
    });
    return initialState;
  });

  const toggleMarker = (key: string) => {
    const newValue = !markerVisibility[key];
    const newVisibility = { ...markerVisibility, [key]: newValue };
    setMarkerVisibility(newVisibility);
    onChangeResourceMarkerVisibility(key as MapMarkerType, newValue);
  };

  const handleShowAllMarkers = () => {
    const newShowAllMarker = !showAllMarker;
    const newVisibility: Record<string, boolean> = {};
    markers.forEach(({ key }) => {
      newVisibility[key] = newShowAllMarker;
      onChangeResourceMarkerVisibility(key as MapMarkerType, newShowAllMarker);
    });
    setMarkerVisibility(newVisibility);
    setShowAllMarker(newShowAllMarker);
  };

  useEffect(() => {
    setLegendLayers(legendTree);
  }, [legendTree]);

  return (
    <div
      ref={containerRef}
      id="legend-panel"
      data-simplebar
      className={`legend-panel${show ? " visible" : ""}`}
    >
      <div className="legend">
        <button type="button" className="legend-close-btn" onClick={onClose}>
          <i className="fas fa-times"></i>
        </button>

        {hazard && (
          <>
            <HazardLegend
              mapId={mapId}
              hazards={hazards}
              hazard={hazard}
              onChangeShowHazardTooltip={onChangeShowHazardTooltip}
              onChangeHazardTime={onChangeHazardTime}
            />
          </>
        )}
        <div
          className={`legend-group stakes ${
            isEnjeuxCollapsed ? "collapsed" : ""
          }`}
        >
          <div
            className="legend-group-header"
            onClick={() => {
              handleToggle("enjeux");
              setIsEnjeuxCollapsed(!isEnjeuxCollapsed);
            }}
          >
            <div className="stake-header">
              <div className="header-flex-pointer">
                <h2>
                  <i className="fas fa-map-marker-alt menu-icon"></i>Enjeux
                </h2>
                <div className="stake-all-visibility-icon">
                  <i
                    className={`fas ${
                      !showAll ? "fa-eye" : "fa-eye-slash"
                    } btn-view`}
                    onClick={(e) => {
                      handleShowAll();
                      e.stopPropagation();
                    }}
                  ></i>
                </div>
              </div>
              <Tooltip
                text={
                  !showAll
                    ? "Afficher toute les couches"
                    : "Masquer toutes les couches"
                }
                position="left"
              >
                <i
                  className={` chevron-icon  fas fa-chevron-${
                    isEnjeuxCollapsed ? "right" : "down"
                  }`}
                  onClick={() => {
                    handleToggle("enjeux");
                    setIsEnjeuxCollapsed(!isEnjeuxCollapsed);
                  }}
                ></i>
              </Tooltip>
            </div>
          </div>
          {!isEnjeuxCollapsed && (
            <div className={`legend-group-container `}>
              {legendLayers.map((layer) => {
                return (
                  <LegendEntry
                    layer={layer}
                    key={layer.uniqueKey}
                    onChange={onChangeLegend}
                    onSelect={onSelectCategory}
                  ></LegendEntry>
                );
              })}
            </div>
          )}
        </div>
        {showLegendTime && (
          <div className="legend-group times">
            <div
              className="legend-group-header"
              onClick={() => {
                handleToggle("temps");
                setIsTempsCollapsed(!isTempsCollapsed);
              }}
            >
              <div className="legend-header">
                <div className="header-flex-pointer ">
                  <h2>
                    <i className="fas fa-clock menu-icon"></i>Temps
                  </h2>
                </div>
                <i
                  className={` fas fa-chevron-${
                    isTempsCollapsed ? "right" : "down"
                  }`}
                  style={{
                    marginLeft: "12px",
                    fontSize: "16px",
                    marginBottom: "4px",
                  }}
                  onClick={() => {
                    handleToggle("temps");
                    setIsTempsCollapsed(!isTempsCollapsed);
                  }}
                ></i>
              </div>
            </div>
            {!isTempsCollapsed && (
              <div className="legend-group-container">
                <li className="time-legend-block">
                  <label>
                    <h3>Affecté</h3>
                  </label>
                  <ul>
                    {timeIntervals &&
                      timeIntervals
                        .filter((i) => i.from < 9999)
                        .map((interval) => {
                          return (
                            <li
                              className={"time-legend-entry"}
                              key={interval.from}
                            >
                              <label>
                                <input
                                  type="checkbox"
                                  checked={interval.checked}
                                  onChange={() =>
                                    onChangeTimeIntervals(interval)
                                  }
                                />
                                <span
                                  className={
                                    "time-legend-text" +
                                    (interval.from < 0 ? " first" : "")
                                  }
                                  style={{ backgroundColor: interval.color }}
                                >
                                  {interval.name}
                                </span>
                              </label>
                            </li>
                          );
                        })}
                  </ul>
                </li>
                <li className="time-legend-block">
                  <label>
                    <h3>
                      <input
                        type="checkbox"
                        checked={
                          timeIntervals?.find((i) => i.from == 9999)?.checked
                        }
                        onChange={() =>
                          onChangeTimeIntervals(
                            timeIntervals?.find(
                              (i) => i.from == 9999
                            ) as HazardDisplayInterval
                          )
                        }
                      />
                      Non affecté
                    </h3>
                  </label>
                </li>
              </div>
            )}
          </div>
        )}
        {showResourcesOnMap && (
          <div
            className={`legend-group resource ${
              isResourceCollapsed ? "collapsed" : ""
            }`}
          >
            <div
              className="legend-group-header"
              onClick={() => {
                handleToggle("ressource"),
                  setIsResourceCollapsed(!isResourceCollapsed);
              }}
            >
              <div className="resource-header">
                <div className="header-flex-pointer">
                  <h2>
                    <i className="fas fa-toolbox menu-icon"></i>Ressources
                  </h2>
                  <Tooltip
                    text={
                      !showAllMarker
                        ? "Afficher toutes les sources"
                        : "Masquer toutes les sources"
                    }
                    position="left"
                  >
                    <div className="resource-all-visibility-icon">
                      <i
                        className={`fas ${
                          !showAllMarker ? "fa-eye" : "fa-eye-slash"
                        } btn-view`}
                        onClick={(e) => {
                          handleShowAllMarkers();
                          e.stopPropagation();
                        }}
                      ></i>
                    </div>
                  </Tooltip>
                </div>
                <i
                  className={`chevron-icon  fas fa-chevron-${
                    isResourceCollapsed ? "right" : "down"
                  }`}
                  onClick={() => {
                    handleToggle("ressource");
                    setIsResourceCollapsed(!isResourceCollapsed);
                  }}
                ></i>
              </div>
            </div>

            {!isResourceCollapsed && (
              <div className={`legend-group-container`}>
                <div
                  className="resource-marker-container"
                  style={{ marginBottom: showLegendTime ? undefined : "2vh" }}
                >
                  {markers.map(({ key, label, icon }) => (
                    <div className="resource-marker">
                      <Markers
                        key={key}
                        keyName={key}
                        label={label}
                        icon={icon}
                        isVisible={markerVisibility[key]}
                        onToggle={toggleMarker}
                      />
                    </div>
                  ))}
                </div>
              </div>
            )}
          </div>
        )}
      </div>
    </div>
  );
};

export default Legend;
