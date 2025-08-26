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
};

export const ImpactsLength = ({ impact }) => {
  return (
    <div className="impacts">
      <div className="impact-list impacts-road">
        {impact.lengths &&
          impact.lengths.find((a) => a.h !== null && a.h !== undefined) && (
            <OverlayTrigger
              placement="right"
              overlay={
                <Tooltip className="impacts-tooltip" id={"length-tooltip"}>
                  <h6>
                    <u>Distance couvertes par hauteurs d'eau</u>
                  </h6>
                  <table>
                    <tbody>
                      {impact.lengths
                        .sort((a, b) => a.h - b.h)
                        .map((imp) => (
                          <tr key={imp.h} className={`impact-` + imp.h}>
                            <td>&gt;{imp.h}cm</td>{" "}
                            <td>
                              {imp.length > 1000
                                ? Math.round(imp.length / 100) / 10 + " km"
                                : Math.round(imp.length) + " m"}
                            </td>
                          </tr>
                        ))}
                    </tbody>
                  </table>
                </Tooltip>
              }
            >
              <div className="impact-list-item">
                <i className="fas fa-ruler-horizontal" />
                <b>
                  {Math.round(
                    impact.lengths.reduce((acc, cur) => {
                      return acc + parseFloat(cur.length);
                    }, 0) / 100
                  ) /
                    10 +
                    " km"}
                </b>
              </div>
            </OverlayTrigger>
          )}

        {Object.keys(IMPACT_TYPES).map((key) => {
          const type = IMPACT_TYPES[key];
          const impacted_items =
            (impact.buildings && impact.buildings[key]) || impact[key];
          if (impacted_items)
            return (
              <OverlayTrigger
                key={key}
                placement="top"
                overlay={
                  <Tooltip id={key + "-tooltip"}>
                    <u>{type.label}</u>
                    <div>
                      Impacté{impacted_items.impacted > 1 ? "s" : ""}:{" "}
                      {impacted_items.impacted} / {impacted_items.total}
                    </div>
                  </Tooltip>
                }
              >
                <div className="impact-list-item" title={type.label}>
                  <i className={`fas ${type.icon}`}></i>
                  {impacted_items.impacted} / {impacted_items.total}
                </div>
              </OverlayTrigger>
            );
        })}
      </div>
    </div>
  );
};
