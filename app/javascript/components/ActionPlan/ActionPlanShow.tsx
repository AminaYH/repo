import axios from "axios";
import React, { useEffect, useState } from "react";
import DOMPurify from "dompurify";
import KeyrosModal from "../Modal";
import { ActionTemplate } from "./models";
import { from_doy } from "./DOYInput";
import { OverlayTrigger, Spinner, Tooltip } from "react-bootstrap";
import { RichTextInput } from "../Input";

import { Contact, Asset, ActionPlan, CrisisCell } from "../../types";

const CommentDisplay = ({ html }: { html: string | undefined }) => {
  if (!html) return <i>Non renseignée</i>;
  const cleanHtml = DOMPurify.sanitize(html);

  return <RichTextInput value={cleanHtml} readOnly={true} />;
};

const ContactShow = ({ id }: { id: number }) => {
  const [contact, setContact] = useState<Contact>();

  useEffect(() => {
    if (id)
      axios
        .get(`/contacts/${id}.json`)
        .then(({ data }) => {
          return setContact(data);
        })
        .catch((err) => {
          console.error(err);
        });
  }, []);

  return contact ? (
    <div className="contact">
      <span>
        {contact.firstName} {contact.lastName}
      </span>
      <br />
      <i>{contact.title}</i>
    </div>
  ) : (
    <Spinner />
  );
};

const AssetShow = ({ id }: { id: number }) => {
  const [asset, setAsset] = useState<Asset>();

  useEffect(() => {
    if (id)
      axios
        .get(`/assets/${id}.json`)
        .then(({ data }) => {
          return setAsset(data);
        })
        .catch((err) => {
          console.error(err);
        });
  }, []);

  return asset ? (
    <div className="asset">
      <span>{asset.assetType}</span>
      <br />
      <i>{asset.identifier}</i>
    </div>
  ) : (
    <Spinner />
  );
};

const MediaShow = ({ value, title }: { value: string; title: string }) => {
  const img_re = /(https?:\/\/.*\.(?:png|jpg|jpeg|gif|webp|avif|bmp))/;
  if (img_re.exec(value)) return <img src={value} alt={title} />;

  return (
    <a href={value} target="_blank" rel="noreferrer">
      {title || "Télécharger"}
    </a>
  );
};

const ActionPlanShow = ({
  id,
  onClose,
  showStakes = false,
}: {
  id: number;
  onClose: () => void;
  showStakes: boolean;
}) => {
  const [actionPlan, setActionPlan] = useState<ActionPlan>();
  const [actionTemplates, setActionTemplates] = useState<
    ActionTemplate | undefined
  >();
  const [crisisCells, setCrisisCells] = useState<CrisisCell[]>([]);
  const [show, setShow] = useState(true);

  const setActionIndex = (actionPlan) => {
    actionPlan.actions.forEach((a, i) => (a.index = i));
  };

  const sortAction = (a, b) => {
    if (!actionTemplates) return 0;
    return (
      actionTemplates.sorted.indexOf(a) - actionTemplates.sorted.indexOf(b)
    );
  };

  const closePlan = () => {
    setShow(false);
    if (onClose) onClose();
  };

  const renderActionValue = (type, value, title) => {
    switch (type) {
      case "doy": {
        const dat = from_doy(value);
        return dat
          ? String(dat[0]).padStart(2, "0") +
              " / " +
              String(dat[1]).padStart(2, "0")
          : "";
      }
      case "media":
        return value === "sms" ? "SMS" : value === "email" ? "EMail" : value;
      case "contact":
        return <ContactShow id={value} />;
      case "asset":
        return <AssetShow id={value} />;
      case "file":
        return <MediaShow value={value} title={title} />;

      default:
        return value;
    }
  };

  const printPlan = () => {
    const divContents = document.getElementById("action-modal")?.innerHTML;
    const frame1 = document.createElement("iframe");
    frame1.name = "frame1";
    frame1.style.position = "absolute";
    frame1.style.top = "-1000000px";
    document.body.appendChild(frame1);
    const frameDoc = frame1.contentWindow
      ? frame1.contentWindow
      : frame1.contentDocument?.document
      ? frame1.contentDocument?.document
      : frame1.contentDocument;
    frameDoc.document.open();
    frameDoc.document.write(`
          <html>
          <head>
              <title>${actionPlan?.name}</title>
              <link href="https://fonts.googleapis.com/css?family=Open+Sans:400,600,700,800" rel="stylesheet" type="text/css">
              <style>
                  body { font-family: Inter, sans-serif; font-size: 13px; line-height: 15px}
                  .modal-header {border-bottom: 1px solid darkgray;}
                  h1 { font-size: 28px; line-height: 35px; margin:0 0 8px }
                  .row { display: flex; margin: 0 -15px; }
                  .col, .col-md-4 { margin: 15px; }
                  .desc { line-height: 18px; }
                  table {
                    border-collapse: collapse;
                    border-spacing: 0;
                    text-align: left;
                  }
                  .table-features tr:not(:last-child) td, .table-features tr:not(:last-child) th {
                    border-bottom: 1px solid #000000;
                  }

                  .col-md-4 {
                    text-align: left;
                  }

                  .summary {
                    font-size: 16px;
                    padding-top: 4px; 
                  }

                  .table-features td, .table-features th {
                    padding: 5px 0 8px;
                    width: 50%;
                    border: none;
                    vertical-align: top;
                  }
                  .table-features td:not(.desc) {
                    text-align: right;
                    padding-right: 4px;
                    vertical-align: middle;
                  }
                  .btn-select {display: none }
                  .offset-md-2 {
                    margin-left: 16.66666667%;
                    width:66.66666667%;
                  }
                  .action-show {
                    margin-bottom: 40px;
                  }
                  .action {
                      border-top: 1px solid darkgray;
                      padding-top: 10px;
                      position: relative;
                  }
                  .action-header {
                    display: -webkit-box;
                    display: -ms-flexbox;
                    display: flex;
                    -webkit-box-align: center;
                    -ms-flex-align: center;
                    align-items: center;
                    margin-bottom: 24px;
                  }

                  .action-header .action-check {
                    position: absolute;
                    margin-left: -40px;
                    margin-top: -10px
                  }

                  .action-header .action-check input[type="checkbox"]:before {
                    content: '';
                    margin-right: 10px;
                    display: inline-block;
                    vertical-align: text-top;
                    width: 16px;
                    height: 16px;
                    border: 2px solid #000000;
                    background: white;
                  }

                  .action .action-index {
                    display: inline-block;
                    text-align: center;
                    padding: 8px 0px;
                    width: 44px;
                    background: #000000;
                    border-radius: 40px;
                    color: #FFFFFF;
                }

                  .action .action-index h3 {
                    font-weight: 700;
                    font-size: 24px;
                    line-height: 29px;
                    margin: 0;
                }

                .action-header .action-title {
                    margin-left: 16px;
                    vertical-align: middle;
                    display:inline-block
                }

              </style>
          </head>
          <body>
              ${divContents}
          </body>
          </html>
      `);
    frameDoc.document.close();
    setTimeout(function () {
      window.frames["frame1"].focus();
      window.frames["frame1"].print();
      document.body.removeChild(frame1);
    }, 500);
  };

  useEffect(() => {
    if (!id) return;
    axios
      .get<ActionPlan>(
        `/action_plans/${id}.json${showStakes ? "?features=1" : ""}`
      )
      .then((response) => {
        const plan = response.data;
        setActionIndex(plan);
        setActionPlan(plan);
      });
  }, [id]);

  useEffect(() => {
    axios
      .get<ActionTemplate>(`/action_plans/action_templates.json`)
      .then(({ data }) => {
        setActionTemplates(data);
        if (actionPlan)
          for (const action of actionPlan.actions)
            if (action.type && !action.specifications) {
              action.specifications = {};
              for (const field of data.templates[action.type].fields)
                action.specifications[field] = undefined;
            }
      });
  }, []);

  useEffect(() => {
    if (!actionPlan) return;
    axios
      .get(
        `/crisis_cells.json${
          actionPlan.organisationId ? "?oid=" + actionPlan.organisationId : ""
        }`
      )
      .then(({ data }) => {
        setCrisisCells(data);
      });
  }, [actionPlan]);

  return (
    <KeyrosModal
      id="action-modal"
      className="action-plan-modal"
      show={show}
      title={
        <>
          <div className="controls">
            <button className="btn btn-select" onClick={() => printPlan()}>
              <i className="fas fa-print"></i>&nbsp;Imprimer
            </button>
            <h2>
              <i
                className={"fas fa-times icon-btn close-btn"}
                onClick={() => closePlan()}
              ></i>
            </h2>
          </div>
          <h1>{actionPlan?.name}</h1>
        </>
      }
      onHide={() => closePlan()}
    >
      <div className="action-plan">
        <div className="row">
          <h2 style={{ marginBottom: 20 }}>General</h2>
          <div className="offset-md-2 offset-lg-3 col-md-8 col-lg-6">
            <table className="table-features" style={{ width: "100%" }}>
              <tbody>
                {actionPlan?.implementationTime && (
                  <tr>
                    <th>Durée de mise en place</th>
                    <td>{actionPlan?.implementationTime}</td>
                  </tr>
                )}
                {actionPlan?.validityTime && (
                  <tr>
                    <th>Durée de validité</th>
                    <td>{actionPlan?.validityTime}</td>
                  </tr>
                )}
                {actionPlan?.hazardLimitation && (
                  <tr>
                    <th>Seuil de validité</th>
                    <td>
                      {actionPlan?.hazardLimitation
                        ? actionPlan?.hazardLimitation + "cm d'eau"
                        : ""}
                    </td>
                  </tr>
                )}
                {actionPlan?.cost && (
                  <tr>
                    <th>Coût de la mise en oeuvre</th>
                    <td>
                      {actionPlan?.cost}
                      {actionPlan?.costUnit}
                    </td>
                  </tr>
                )}
              </tbody>
            </table>
            {actionPlan?.staff ? (
              <div>
                <b>Ressources humaines</b>
                {actionPlan?.staff}
              </div>
            ) : (
              <></>
            )}
            {actionPlan?.skills !== "" ? (
              <div>
                <b>Compétences requises</b>
                {actionPlan?.skills || "/"}
              </div>
            ) : (
              <></>
            )}
            {actionPlan?.assets.length ? (
              <div>
                <b>Ressources techniques</b>
                <ul className="req-assets">
                  {actionPlan?.assets?.map(([k, cnt]) => (
                    <li key={k}>
                      {k}: {cnt}
                    </li>
                  ))}
                </ul>
              </div>
            ) : (
              <></>
            )}
          </div>
        </div>
        <div className="row">
          <h2 style={{ marginBottom: 20 }}>Description</h2>

          <div className="col">
            <CommentDisplay html={actionPlan?.comment} />
          </div>
        </div>
        <hr />
        <h2 style={{ marginBottom: 20 }}>Actions à réaliser</h2>
        <div className="row">
          <div className="offset-md-2 offset-lg-3 col-md-8 col-lg-6">
            {actionPlan?.actions.map((action) => (
              <div
                className="action action-show"
                key={`action-${action.index}`}
              >
                <div className="action-details">
                  <div className="action-header">
                    <div className="action-check">
                      <input type="checkbox" />
                    </div>
                    <div className="action-index">
                      <h3>{(action.index + 1).toString().padStart(2, "0")}</h3>
                    </div>
                    <div className="action-title">
                      <h2>{action.title}</h2>
                    </div>
                    <div className="float-end">
                      <div className="action-crisis-cells read-only">
                        {crisisCells.map((cell) => (
                          <OverlayTrigger
                            key={cell.id}
                            placement="bottom"
                            overlay={
                              <Tooltip id={cell.id + "-tooltip"}></Tooltip>
                            }
                          >
                            <label title={`Cellule: ${cell.name}`}>
                              <input
                                type="checkbox"
                                value={cell.id}
                                checked={
                                  action.crisisCells.indexOf(cell.id) >= 0
                                }
                                style={{ display: "none" }}
                              />
                              <div
                                style={{
                                  backgroundColor: cell.color,
                                  maskImage: `url('/crisis_cells/${cell.id}/icon.svg')`,
                                }}
                              />
                            </label>
                          </OverlayTrigger>
                        ))}
                      </div>
                    </div>
                  </div>
                  {action.specifications &&
                    Object.keys(action.specifications)
                      .filter((key) => action.specifications[key])
                      .sort(sortAction)
                      .map((key) => {
                        const type = actionTemplates?.fields[key]
                          ? actionTemplates.fields[key].type
                          : "text";
                        const label = actionTemplates?.fields[key]
                          ? actionTemplates.fields[key].label
                          : "";
                        return (
                          <div className="action-row" key={key}>
                            <b>{label}</b>
                            {renderActionValue(
                              type,
                              action.specifications[key],
                              type === "file"
                                ? action.specifications["docCaption"]
                                : undefined
                            )}
                          </div>
                        );
                      })}
                </div>
              </div>
            ))}
          </div>
        </div>
      </div>
    </KeyrosModal>
  );
};
export default ActionPlanShow;
