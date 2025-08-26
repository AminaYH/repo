import axios from "axios";
import React, { useEffect, useState } from "react";
import Plotly from "plotly.js-dist-min";

export interface WaterStation {
  id: number | undefined;
  layerId: number | undefined;
  label: string | undefined;
  type: string | undefined;
}

export const WaterLevelChart = ({
  title,
  layerId,
  stationId,
  compact = false,
  defaultVariable = "height",
}) => {
  const [loading, setLoading] = useState(true);
  const [variable, setVariable] = useState(defaultVariable);
  const [zich, setZich] = useState(undefined);

  useEffect(() => {
    setLoading(true);
    axios
      .get(`/layers/${layerId}/features/${stationId}/vigicrues?var=` + variable)
      .then(({ data }) => {
        if (
          !data ||
          !document.getElementById("water-heights-plot-" + stationId)
        )
          return;

        const layout = {
          title: compact ? undefined : title,
          plot_bgcolor: "rgba(255, 255, 255, 0.45);",
          paper_bgcolor: "rgba(255, 255, 255, 0.0);",
          font: { color: "#000000", size: 10 },
          showlegend: false,
          xaxis: {
            fixedrange: true,
            tickformat: "%d/%m %H:%M",
            linecolor: "#888",
            tickcolor: "#888",
            gridcolor: "#666",
          },
          yaxis: {
            title: variable === "height" ? "Hauteur d'eau (m)" : "Débit (m³/s)",
            fixedrange: true,
            linecolor: "#888",
            tickcolor: "#888",
            gridcolor: "#666",
          },
          margin: compact
            ? { l: 40, r: 10, b: 5, t: 5 }
            : { l: 40, r: 10, b: 45, t: 20 },
          height: compact ? 100 : 240,
        };
        if (data["obs"]) {
          let obs = [
            {
              x: Object.keys(data["obs"]).map((d) => new Date(d)),
              y: Object.values(data["obs"]),
              line: { width: 3 },
              hovertemplate:
                "%{y}" +
                (variable === "height" ? "m" : "m³/s") +
                "<extra> %{x}</extra>",
            },
          ];
          Plotly.newPlot("water-heights-plot-" + stationId, {
            data: obs,
            layout: layout,
          });
        }
        setLoading(false);

        if (data.zich !== undefined)
          setZich(data.zich ? "Disponible" : "Indisponible");
      });
  }, [layerId, stationId, variable]);

  return (
    <>
      {loading && (
        <div style={{ textAlign: "center" }}>
          <i className="fas fa-spinner fa-spin"></i> Chargement des mesures en
          cours ...
        </div>
      )}
      {!compact && (
        <div className="station-variable-switch">
          <label>Hauteur</label>
          <label className="switch switch-success switch-3d switch-xs">
            <input
              type="checkbox"
              className="switch-input form-control form-check-input"
              defaultChecked={variable !== "height"}
              onChange={(e) => {
                setVariable(e.currentTarget.checked ? "flowrate" : "height");
              }}
            ></input>
            <span
              data-on="Débit"
              data-off="Hauteur"
              className={"switch-label"}
            ></span>
            <span className={"switch-handle"}></span>
          </label>
          <label>Débit</label>
        </div>
      )}
      <div
        id={`water-heights-plot-${stationId}`}
        className={"no-controls"}
      ></div>
      {zich !== undefined && (
        <div>
          <b>ZICH: </b>
          {zich}
        </div>
      )}
    </>
  );
};
