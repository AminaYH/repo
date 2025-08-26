import React, { useEffect, useState, useRef, useMemo } from "react";
import { useHazardStore, useProjectionStore, useMapStore } from "../../store";

import RangeSlider from "../Slider/RangeSlider";
import HazardSelect from "../Select/HazardSelect";
import SwellingIcon from "../Icons/SwellingIcon";

import type { Hazard, HazardItem } from "../../types";
import { Tooltip } from "../Tooltip";

const hazardNameIconDictionary = [
  {
    name: "Crue",
    icon: <i className="fas fa-water menu-icon" />,
  },
  {
    name: "Retrait-gonflement des argiles",
    icon: <SwellingIcon />,
  },
];

const HazardLegend = ({
  mapId,
  hazards,
  hazard,
  onChangeShowHazardTooltip,
  onChangeHazardTime,
}: {
  mapId: string;
  hazards: HazardItem[] | undefined;
  hazard: Hazard;
  onChangeShowHazardTooltip: (show: boolean) => void;
  onChangeHazardTime: (interval: number) => void;
}) => {
  const selectedHazardId = useHazardStore((state) => state.selectedHazardId);
  const setSelectedHazardId = useHazardStore(
    (state) => state.setSelectedHazardId
  );

  const selectedProjection = useProjectionStore(
    (state) => state.selectedProjection
  );
  const mapMode = useMapStore((state) => state.mapMode);
  const selectedForecast = useMemo(() => {
    return selectedProjection?.type === "forecast"
      ? selectedProjection
      : undefined;
  }, [selectedProjection]);

  const playInterval = useRef<NodeJS.Timeout | null>(null);
  const [forecastInterval, setForecastInterval] = useState<number>(0);
  const [forecastHorizon, setForecastHorizon] = useState<number>(0);
  const [tooltipVisible, setTooltipVisible] = useState<boolean>(true);

  // Tooltip visibility effect
  useEffect(() => {
    onChangeShowHazardTooltip?.(tooltipVisible);
  }, [tooltipVisible]);

  // Setup forecast from selectedForecast
  useEffect(() => {
    if (selectedForecast?.layers) {
      const firstKey = Object.keys(selectedForecast.layers)[0];
      const startInterval = parseInt(firstKey);
      setForecastInterval(startInterval);
      const horizon = Math.max(
        ...selectedForecast.forecastableModel.timeIntervals.map((i) => i.from)
      );
      setForecastHorizon(horizon);
    }
  }, [selectedForecast]);

  // Cleanup interval on unmount
  useEffect(() => {
    return () => {
      if (playInterval.current) clearInterval(playInterval.current);
    };
  }, []);

  const riskLegend = (fill, unit): JSX.Element[] => {
    const ret: JSX.Element[] = [];
    if (!fill) return ret;
    let w = 0;
    if (fill[0] === "match") {
      const interval = fill.length > 12 ? 2 : 1;
      const colorFill = fill.slice(2, -1);
      for (let i = 0; i < colorFill.length; i += 2) {
        const h = colorFill[i];
        const c = colorFill[i + 1];
        if (i < colorFill.length - 2) w = colorFill[i + 2] - h || 1;
        if ((i / 2) % interval === 0) {
          ret.push(
            <div
              key={i}
              className="risk-legend-entry"
              style={{ flex: w, backgroundColor: c }}
            >
              <span className="risk-legend-text">
                {h + (interval === 1 ? unit : "")}
              </span>
            </div>
          );
        }
      }
    } else if (fill[0] === "case") {
      const colorFill = fill.slice(1, -1).filter((a) => a[0] !== "==");
      let h = 0;
      const interval = colorFill.length > 15 ? 2 : 1;
      for (let i = 0; i < colorFill.length; i += 2) {
        const expr = colorFill[i];
        const c = colorFill[i + 1];
        if (i < colorFill.length - 2) w = expr[2] - h;
        ret.push(
          <div
            key={i}
            className="risk-legend-entry"
            style={{ flex: w, backgroundColor: c }}
          >
            {(i / 2) % interval === 0 ? (
              <span className="risk-legend-text">
                {h + (interval === 1 ? unit : "")}
              </span>
            ) : null}
          </div>
        );
        h = expr[2];
      }
    }
    return ret;
  };

  const handleHazardChange = (selectedHazardId) => {
    localStorage.setItem(`${mapId}-hazardId`, selectedHazardId.toString());
    setSelectedHazardId(selectedHazardId);
  };

  const hazardOptions = useMemo(() => {
    return hazards?.map(({ id, name }) => ({
      value: id,
      label: name,
      icon: hazardNameIconDictionary.find((item) => item.name === name)?.icon,
    }));
  }, [hazards]);

  return (
    <div className="legend-group risks">
      <div className="legend-group-header">
        {selectedHazardId && hazardOptions && hazardOptions.length > 0 && (
          <div>
            <HazardSelect
              name="hazard"
              label="Aléa"
              dropdownLabel="Sélectionner un aléa"
              options={hazardOptions}
              value={selectedHazardId}
              onChange={handleHazardChange}
              disabled={mapMode === "selection"}
            />
          </div>
        )}
      </div>
      {hazard?.layerPaint && (
        <div className="legend-group-container">
          <div className="risk-legend-header">
            <h5>{hazard?.variableName}</h5>
            <Tooltip
              text={
                tooltipVisible
                  ? "Afficher la hauteur d'eau sous la souris"
                  : "Ne plus afficher la hauteur d'eau sous la souris"
              }
              position="left"
            >
              <div className="risk-legend-header-icon">
                <i
                  className={`fas ${
                    tooltipVisible ? "fa-comment-slash" : "fa-comment"
                  }`}
                  onClick={() => setTooltipVisible(!tooltipVisible)}
                />
              </div>
            </Tooltip>
          </div>
          <div className="risk-legend">
            {hazard &&
              riskLegend(hazard.layerPaint?.fillColor, hazard?.unit ?? "")}
          </div>

          {selectedForecast && (
            <RangeSlider
              value={forecastInterval}
              max={forecastHorizon}
              step={1}
              onChange={(value) => {
                setForecastInterval(value);
                onChangeHazardTime?.(value);
              }}
              dateFrom={selectedForecast.issuedAt}
            />
          )}
        </div>
      )}
    </div>
  );
};

export default HazardLegend;
