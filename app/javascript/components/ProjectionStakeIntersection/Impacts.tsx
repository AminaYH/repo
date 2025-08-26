import React from "react";
import { OverlayTrigger, Tooltip } from "react-bootstrap";

const IMPACT_TYPES = {
  skyscraper: { icon: "fa-building", label: "Immeuble de grande hauteur" },
  groupHousing: { icon: "fa-city", label: "Habitat collectif" },
  individualHousing: { icon: "fa-house-user", label: "Habitat individuel" },
  publicAccess: {
    icon: "fa-hospital-user",
    label: "Bâtiment recevant du public",
  },
  industrialAgricultural: {
    icon: "fa-industry",
    label: "Industriel ou agricole",
  },
  other: { icon: "fa-warehouse", label: "Autre bâtiment" },
  roads: { icon: "fa-road", label: "Tronçons de route" },
  population: {
    new_line: true,
    icon: "fa-users",
    label: "Population impactée",
  },
  children: { icon: "fa-child", label: "dont enfants" },
  elders: { icon: "fa-blind", label: "dont personnes agées" },
};

const hasAreaImpacts = (impact) => {
  return (
    impact.areas && impact.areas.find((a) => a.h !== null && a.h !== undefined)
  );
};

export const Impacts = ({ impact, placement = "right" }) => {
  return (
    <div className="impacts">
      {hasAreaImpacts(impact) && (
        <>
          <i className="fas fa-sign" />
          <OverlayTrigger
            placement={placement}
            overlay={
              <Tooltip className="impacts-tooltip" id={"area-tooltip"}>
                <h6>
                  <u>Hauteurs d'eau sur l'emprise au sol</u>
                </h6>
                <table>
                  <tbody>
                    {impact.areas
                      .filter((a) => a.h != null)
                      .sort((a, b) => a.h - b.h)
                      .map((imp) => (
                        <tr key={imp.h} className={`impact-` + imp.h}>
                          <td>&gt;{imp.h}cm</td>
                          <td>{Math.round(imp.area * 100)}%</td>
                        </tr>
                      ))}
                  </tbody>
                </table>
              </Tooltip>
            }
          >
            <div className="impacts-gauge">
              {impact.areas
                .filter((a) => a.h != null)
                .sort((a, b) => a.h - b.h)
                .map((imp) => (
                  <div
                    key={imp.h}
                    className={`impact-gauge impact-` + imp.h}
                    style={{ width: Math.round(imp.area * 100) }}
                  ></div>
                ))}
            </div>
          </OverlayTrigger>
        </>
      )}
      {impact.areas && impact.areas[0]?.f1 && (
        <>
          <i className="fas fa-warning" />
          <span>Niveau d'aléa: {impact.areas[0].f1}</span>
        </>
      )}
      <div className={`impact-list`}>
        {Object.keys(IMPACT_TYPES).map((key) => {
          const type = IMPACT_TYPES[key];
          const impacted_items =
            (impact.buildings && impact.buildings[key]) ||
            (impact.population && impact.population[key]) ||
            impact[key];
          if (
            impacted_items &&
            (impacted_items > 0 ||
              impacted_items.impacted > 0 ||
              impacted_items.ziniImpacted > 0)
          )
            return (
              <React.Fragment key={key}>
                {type.new_line ? <br /> : <></>}
                <OverlayTrigger
                  key={key}
                  placement="top"
                  overlay={
                    <Tooltip id={key + "-tooltip"}>
                      <u>{type.label}</u>
                      <div>
                        {impacted_items.impacted !== undefined ? (
                          <div>
                            Impacté{impacted_items.impacted > 1 ? "s" : ""}:
                            &nbsp;
                            {impacted_items.impacted} / {impacted_items.total}
                          </div>
                        ) : (
                          <div>{impacted_items}</div>
                        )}
                        {impacted_items.ziniImpacted ? (
                          <div>
                            Réseaux, impact{" "}
                            {impact.zini == 202 ? "fort" : "modéré"}:&nbsp;
                            {impacted_items.ziniImpacted} /{" "}
                            {impacted_items.total}
                          </div>
                        ) : (
                          <></>
                        )}
                      </div>
                    </Tooltip>
                  }
                >
                  <div className="impact-list-item" title={type.label}>
                    {impacted_items.impacted !== undefined ? (
                      <>
                        <i className={`fas ${type.icon}`}></i>
                        {impacted_items.impacted ? impacted_items.impacted : ""}
                        {impacted_items.ziniImpacted ? (
                          <span className="zini-building-impact">
                            <i className={`fas fa-bolt`}></i>
                            {impacted_items.ziniImpacted}
                          </span>
                        ) : (
                          ""
                        )}
                        /{impacted_items.total}
                      </>
                    ) : (
                      <>
                        <i className={`fas ${type.icon}`}></i>
                        {impacted_items}
                      </>
                    )}
                  </div>
                </OverlayTrigger>
              </React.Fragment>
            );
        })}
      </div>
      {!(impact.areas && impact.areas.find((a) => a.h !== null)) &&
        !impact.buildings &&
        impact.zini && (
          <>
            <OverlayTrigger
              placement="right"
              overlay={
                <Tooltip className="impacts-tooltip" id={"area-tooltip"}>
                  <h6>
                    <u>Potentielles fragilités réseaux</u>
                  </h6>
                  <span>Impact {impact.zini == 202 ? "fort" : "modéré"}</span>
                </Tooltip>
              }
            >
              <div className="impact-list">
                <div className="impact-list-item">
                  <i className="fas fa-bolt"></i>
                  <span className="impact-text">
                    Impact {impact.zini == 202 ? "fort" : "modéré"}
                  </span>
                </div>
              </div>
            </OverlayTrigger>
          </>
        )}
    </div>
  );
};
