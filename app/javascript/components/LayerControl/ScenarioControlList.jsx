import React, { useEffect, useState, useRef } from "react";
import moment from "moment";

const ScenarioControlList = ({
  layerStyle,
  showTooltip,
  onChangeInterval,
  currentForecast,
}) => {
  const slider = useRef();
  const playTo = useRef(null);
  const [forecastInterval, setForecastInterval] = useState(0);
  const [forecastHorizon, setForecastHorizon] = useState(undefined);
  const [forecastPlaying, setForecastPlaying] = useState(false);
  const [tooltipVisible, setTooltipVisible] = useState(true);
  let currentInterval = 0;
  useEffect(() => {
    if (showTooltip) showTooltip(tooltipVisible);
  }, [tooltipVisible]);

  useEffect(() => {
    if (currentForecast && currentForecast.layers && Object.keys(currentForecast.layers).length) {
      currentInterval = parseInt(Object.keys(currentForecast.layers)[0]);
      setCurrentInterval(currentInterval)
      const horizon = Math.max(...currentForecast.forecastableModel.timeIntervals.map(i => i.from))
      setForecastHorizon(horizon)
    }
  }, [currentForecast])

  useEffect(() => {
    if (slider.current) {
      if (currentInterval) {

        $(slider.current).slider("setValue", currentInterval);
      }
      $(slider.current)
        .slider()
        .on("change", (e) => {
          e.preventDefault();
          const target = $(e.currentTarget);
          currentInterval = target.slider("getValue");
          setCurrentInterval(currentInterval);
        });
    }
  }, [slider, currentForecast, forecastHorizon]);

  const stepForecast = (interval) => {
    $(slider.current).slider("setValue", interval);
    setCurrentInterval(interval);

    interval += 1;
    if (interval < 71)
      playTo.current = setTimeout(() => stepForecast(interval), 350);
    else setForecastPlaying(false);
  };

  const setCurrentInterval = (interval) => {
    if (onChangeInterval) onChangeInterval(interval);
    setForecastInterval(interval);
  }

  const pauseForecast = () => {
    setForecastPlaying(false);
    clearTimeout(playTo.current);
  };

  const playForecast = () => {
    setForecastPlaying(true);
    if (forecastInterval >= forecastHorizon) stepForecast(0);
    else stepForecast(forecastInterval);
  };

  const riskLegend = (fill, unit) => {
    let ret = [];
    if (!fill) return;
    let w = 0;
    if (fill[0] === "match") {
      let interval = 1;
      if (fill.length > 12) interval = 2;
      let colorFill = fill.slice(2, fill.length - 1);
      for (let i = 0; i < colorFill.length; i += 2) {
        const h = colorFill[i];
        const c = colorFill[i + 1];
        if (i < colorFill.length - 2) w = (colorFill[i + 2] - h) || 1;

        if ((i / 2) % interval === 0)
          ret.push(
            <div
              key={i}
              className="risk-legend-entry"
              style={{ flex: w, backgroundColor: c }}
            >
              <span className="risk-legend-text">
                {h + (interval === 1 ? unit : "")}
              </span>
            </div>,
          );
      }
    } else if (fill[0] === "case") {
      let colorFill = fill
        .slice(1, fill.length - 1)
        .filter((a) => a[0] != "==");
      let h = 0;
      for (let i = 0; i < colorFill.length; i += 2) {
        const expr = colorFill[i];
        const c = colorFill[i + 1];
        if (i < colorFill.length - 2) w = expr[2] - h;

        let interval = 1;
        if (colorFill.length > 15) interval = 2;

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
            ) : (
              ""
            )}
          </div>,
        );
        h = expr[2];
      }
    }
    return ret;
  };

  return (
    <div className="legend-group risks">
      <div className="legend-group-header">
        <h2>
          <i className="fas fa-water menu-icon" /> Aléas
          <i
            className={`fas ${tooltipVisible ? "fa-comment" : "fa-comment-slash"} btn-view`}
            title={
              tooltipVisible
                ? "Ne plus afficher la hauteur d'eau sous la souris"
                : "Afficher la hauteur d'eau sous la souris"
            }
            onClick={() => setTooltipVisible(!tooltipVisible)}
          ></i>
        </h2>
      </div>
      <div className="legend-group-container">
        <h3>{layerStyle?.variableName}</h3>
        <div className="risk-legend">
          {layerStyle && riskLegend(layerStyle?.layerPaint?.fillColor, layerStyle?.unit ?? "")}
        </div>
        {currentForecast && forecastHorizon && (
          <div className="forecast-time-navigator">
            <input
              id={`time-selector`}
              ref={slider}
              className="slider layer-opacity"
              type="text"
              data-slider-min="0"
              data-slider-max={forecastHorizon}
              data-slider-step="1"
              data-slider-value={forecastInterval}
            />
            <span style={{ display: "inline-block", fontSize: "12px" }}>
              {moment(currentForecast.issuedAt)
                .utc()
                .add(forecastInterval, "hour")
                .format("DD.MM.YY")}
              &nbsp;
              {moment(currentForecast.issuedAt)
                .utc()
                .add(forecastInterval, "hour")
                .format("HH:mm")}
            </span>
            {forecastPlaying ? (
              <i
                className="fas fa-pause icon-btn mx-1"
                onClick={pauseForecast}
              />
            ) : (
              <i className="fas fa-play icon-btn mx-1" onClick={playForecast} />
            )}
          </div>
        )}
      </div>
    </div>
  );
};

export default ScenarioControlList;
