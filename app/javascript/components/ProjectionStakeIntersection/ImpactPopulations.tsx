import React from "react";

export const ImpactPopulations = ({ summary }) => {
  return (
    <div className="impacts-summary">
      <ul>
        <li>
          <b>
            <i className="fas fa-users" style={{ float: "left" }} />
            Population impactée
          </b>{" "}
          (estimation):{" "}
          <div className="summary-figure">{summary.population || "-"}</div>
        </li>
        <li>
          <span>dont enfants</span>:{" "}
          <div className="summary-figure">{summary.children || "-"}</div>
        </li>
        <li>
          <span>dont personnes agées</span>:{" "}
          <div className="summary-figure">{summary.elders || "-"}</div>
        </li>
      </ul>
    </div>
  );
};
