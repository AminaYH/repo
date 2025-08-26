import React from "react";
import { useField } from "formik";
import { FACILITIES } from "./FacilitiesEditor";

const FacilitiesForm = ({ ...props }) => {
  const [field, meta, helpers] = useField(props.name);
  const { value } = meta;
  const { setValue } = helpers;

  const handleChange = (name, count) => {
    const row = (value || []).find((val) => val.name === name);
    if (!row) value.push({ name: name, number: count });
    else if (count) row["number"] = count;
    else
      value.splice(
        (value || []).findIndex((val) => val.name === name),
        1,
      );
    setValue([...value]);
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
        </tbody>
      </table>
    </div>
  );
};

export default FacilitiesForm;
