import { Field } from "formik";
import React, { useState } from "react";
import DOYInput from "./DOYInput";
import MediaTypeInput from "./MediaTypeInput";
import ContactSearch from "./ContactSearch";
import AssetSearch from "./AssetSearch";
import { OverlayTrigger, Tooltip } from "react-bootstrap";
import DocumentSearch from "./DocumentSearch";

const ActionItem = ({
  item,
  commonProps: { remove, actionTemplates, crisisCells },
  dragHandleProps,
}) => {
  const action = item;
  const index = item.index;
  const [comment, setComment] = useState(
    Boolean(action.specifications["optionalComment"])
  );
  const renderAction = (type, index, key, value) => {
    const label = (
      <label className="form-label mb-0">
        {actionTemplates?.fields[key] ? actionTemplates.fields[key].label : key}
      </label>
    );
    const rowKey = `action-${index}-${key}`;
    const name = `actions.${index}.specifications.${key}`;
    switch (type) {
      case "doy":
        return (
          <div className="form-group col-sm-6" key={rowKey}>
            {label}
            <DOYInput name={name} value={value || undefined} />
          </div>
        );
      case "media":
        return (
          <div className="form-group col-sm-12" key={rowKey}>
            {label}
            <MediaTypeInput name={name} value={value || undefined} />
          </div>
        );
      case "contact":
        return (
          <div className="form-group col-sm-12" key={rowKey}>
            {label}
            <ContactSearch name={name} value={value || undefined} />
          </div>
        );
      case "asset":
        return (
          <div className="form-group col-sm-12" key={rowKey}>
            {label}
            <AssetSearch name={name} value={value || undefined} />
          </div>
        );
      case "textarea":
        return (
          <div className="form-group col-sm-12" key={rowKey}>
            {label}{" "}
            <Field
              name={name}
              as="textarea"
              className={`form-control`}
              value={value || undefined}
            />
          </div>
        );
      case "comment":
        return (
          <>
            {!comment && (
              <button
                type="button"
                onClick={() => {
                  setComment(true);
                }}
                className="btn btn-link pull-right"
              >
                + Ajouter un commentaire...
              </button>
            )}
            {comment && (
              <div className="form-group col-sm-12" key={rowKey}>
                {label}{" "}
                <Field
                  name={name}
                  as="textarea"
                  className={`form-control`}
                  value={value || undefined}
                />
              </div>
            )}
          </>
        );
      case "file":
        return (
          <div className="form-group col-sm-12" key={rowKey}>
            {label}
            <DocumentSearch name={name} value={value}></DocumentSearch>{" "}
          </div>
        );
      default:
        return (
          <div className="form-group col-sm-12" key={rowKey}>
            {label}{" "}
            <Field
              name={name}
              as="input"
              type={type}
              className={`form-control`}
              value={value || undefined}
            />
          </div>
        );
    }
  };

  const toggleCell = (id) => {
    const ind = action.crisisCells.indexOf(id);
    if (ind >= 0) action.crisisCells.splice(ind, 1);
    else action.crisisCells.push(id);
  };

  return (
    <div className="row action" key={`action-${index}`}>
      <div className="col-sm-4">
        <span className="grippy" {...dragHandleProps} />
        <div className="action-index">
          <h3>{(index + 1).toString().padStart(2, "0")}</h3>
        </div>
        <div className="action-reorder"></div>
        <div className="action-title">
          <h2>{action.title}</h2>
        </div>
        <div className="action-crisis-cells-title">Cellules impliquées</div>
        <div className="action-crisis-cells">
          {crisisCells.map((cell) => (
            <OverlayTrigger
              key={cell.id}
              placement="bottom"
              overlay={<Tooltip id={cell.id + "-tooltip"}>{cell.name}</Tooltip>}
            >
              <label>
                <input
                  type="checkbox"
                  value={cell.id}
                  defaultChecked={action.crisisCells.indexOf(cell.id) >= 0}
                  style={{ display: "none" }}
                  onClick={() => toggleCell(cell.id)}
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
      <div className="col-sm-8">
        <div className="clearfix" style={{ height: 10 }}>
          <button
            type="button"
            className="btn btn-sm btn-outline-danger btn-trash"
            onClick={() => remove(action)}
          >
            <i className="fas fa-trash"></i>
          </button>
        </div>
        <div className="action-details">
          <div className="form-group col-sm-12">
            <label className="form-label required mb-0">Désignation</label>
            <div>
              <Field
                name={`actions.${index}.title`}
                className={`form-control`}
                placeholder="Un titre pour désigner cette action"
              />
            </div>
          </div>
          {action.specifications &&
            Object.keys(action.specifications)
              // .sort(
              //   (a, b) =>
              //     actionTemplates.sorted.indexOf(a) -
              //     actionTemplates.sorted.indexOf(b)
              // )
              .map((key) => {
                const type = actionTemplates.fields[key]
                  ? actionTemplates.fields[key].type
                  : "text";
                return renderAction(
                  type,
                  index,
                  key,
                  action.specifications[key]
                );
              })}
        </div>
      </div>
    </div>
  );
};
export default ActionItem;
