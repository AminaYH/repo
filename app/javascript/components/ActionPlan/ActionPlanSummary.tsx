import React from "react";

export const ActionPlanSummary = ({
  actionPlan,
  openPlan = undefined,
  withTitle = true,
}) => {
  return (
    <div
      className={`action-plan ${withTitle ? "" : "small"}`}
      key={actionPlan.id}
    >
      {withTitle && <h2>{actionPlan.name} </h2>}
      <table className="table-features">
        <tbody>
          <tr>
            <td colSpan={2}>
              <h3>Général</h3>
            </td>
          </tr>
          <tr>
            <th>Durée de mise en place</th>
            <td>{actionPlan.implementationTime}</td>
          </tr>
          <tr>
            <th>Durée de validité</th>
            <td>{actionPlan.validityTime}</td>
          </tr>

          <tr>
            <th>Commentaire</th>
            <td>
              <div className="comments pre">{actionPlan.commentPlain}</div>
            </td>
          </tr>
          <tr>
            <th>Seuil de validité</th>
            <td>
              {actionPlan.hazardLimitation
                ? actionPlan.hazardLimitation + "cm d'eau"
                : ""}
            </td>
          </tr>
          <tr>
            <th>Coût de la mise en oeuvre</th>
            <td>
              {actionPlan.cost}
              {actionPlan.costUnit}
            </td>
          </tr>
        </tbody>
      </table>
      <table className="table-features">
        <tbody>
          <tr>
            <td colSpan={2}>
              <h3>Ressources</h3>
            </td>
          </tr>
          <tr>
            <th>Ressources humaines</th>
            <td>{actionPlan.staff}</td>
          </tr>
          <tr>
            <th>Compétences requises</th>
            <td>{actionPlan.skills || "/"}</td>
          </tr>
          <tr>
            <th>Ressources techniques</th>
            <td>
              <ul className="req-assets">
                {actionPlan.assets.map(([k, cnt]) => (
                  <li key={k}>
                    {k}: {cnt}
                  </li>
                ))}
              </ul>
            </td>
          </tr>
        </tbody>
      </table>
      {withTitle && (
        <button
          className="btn btn-select"
          onClick={() => openPlan(actionPlan.id)}
        >
          Sélectionner
        </button>
      )}
    </div>
  );
};
