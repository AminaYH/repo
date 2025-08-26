import { useField } from "formik";
import React, { useState } from "react";

const OneToFiveInput = ({ ...props }) => {
  const [field, meta, helpers] = useField(props.name);
  const { value } = meta;
  const { setValue } = helpers;
  const [selected, setSelected] = useState(value);
  const changed = (e) => {
    setSelected(e.currentTarget.value);
    setValue(e.currentTarget.value);
  };

  return (
    <div className="radio-container">
      {["1", "2", "3", "4", "5"].map((level) => (
        // <div>{level}</div>
        <label className="criticity-radio" key={level}>
          <input
            type="radio"
            name={props.name}
            disabled={props.disabled}
            value={level}
            onChange={changed}
            checked={selected == level}
          />
          <span>{level}</span>
        </label>
      ))}
    </div>
  );
};
export default OneToFiveInput;
