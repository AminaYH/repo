import React, { useState } from "react";

export const FACILITIES = ["Lits", "Couvertures", "WC", "Douches", "Cuisines"];

const FacilitiesEditor = ({ value, onValueChange, stopEditing }) => {
  const handleChange = (name, count) => {
    const row = (value || []).find((val) => val.name === name);
    if (!row) value.push({ name: name, number: count });
    else if (count) row["number"] = count;
    else
      value.splice(
        (value || []).findIndex((val) => val.name === name),
        1,
      );
    onValueChange([...value]);
  };

  return (
    <div className="shelter-facilities">
      <table>
        <tbody>
          {FACILITIES.map((v) => {
            const row = (value || []).find((val) => val.name === v);
            return (
              <tr>
                <td>
                  <input
                    type="number"
                    className={`form-control form-control-sm`}
                    value={row ? row.number : undefined}
                    onChange={(e) => handleChange(v, e.target.value)}
                  />
                </td>
                <td>
                  <b>{v}</b>
                </td>
              </tr>
            );
          })}
          {stopEditing && (
            <tr>
              <td colSpan={2}>
                <button
                  type="button"
                  className="btn btn-dark btn-sm"
                  style={{ width: "100%" }}
                  onClick={() => stopEditing()}
                >
                  Fermer
                </button>
              </td>
            </tr>
          )}
        </tbody>
      </table>
    </div>
  );
};

export default FacilitiesEditor;
