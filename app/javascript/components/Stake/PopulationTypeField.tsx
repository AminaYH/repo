import { useField } from "formik";
import React, { useEffect, useState } from "react";

const PopulationTypeField = ({ ...props }) => {
  const [field, meta, helpers] = useField(props.name);
  const { value } = meta;
  const { setValue } = helpers;
  const [selected, setSelected] = useState(value || []);
  const [others, setOthers] = useState("");

  useEffect(() => {
    const othersIndex = selected.findIndex(
      (s) => populationTypes.indexOf(s) < 0,
    );
    if (othersIndex >= 0) setOthers(selected[othersIndex]);
  }, [selected]);

  const affect = (selected) => {
    setSelected(selected.slice());
    setValue(selected.slice());
  };

  const changed = (e) => {
    if (e.currentTarget.checked) selected.push(e.currentTarget.value);
    else
      selected.splice(
        selected.findIndex((s) => s === e.currentTarget.value),
        1,
      );
    affect(selected);
  };

  const otherChanged = (e) => {
    if (e.currentTarget.checked) selected.push(others);
    else
      selected.splice(
        selected.findIndex((s) => s === others),
        1,
      );
    affect(selected);
  };

  const otherValueChanged = (e) => {
    const otherIndex = selected.findIndex((s) => s === others);
    setOthers(e.currentTarget.value);
    if (otherIndex >= 0) {
      selected[otherIndex] = e.currentTarget.value;
      affect(selected);
    }
  };

  const populationTypes = [
    "Personnes âgées",
    "Personnes à mobilité réduite",
    "Personnes malades",
    "Jeunes enfants",
    "Non francophones",
  ];

  return (
    <div className="checkbox-container">
      {populationTypes.map((populationType) => (
        // <div>{level}</div>
        <label className="population-checkbox" key={populationType}>
          <input
            type="checkbox"
            disabled={props.disabled}
            value={populationType}
            onChange={changed}
            checked={selected.find((s) => s === populationType)}
          />
          <span>{populationType}</span>
        </label>
      ))}
      <label className="population-checkbox" key={"other"}>
        <input
          type="checkbox"
          disabled={props.disabled}
          value="others"
          onChange={otherChanged}
          checked={
            selected.findIndex((s) => populationTypes.indexOf(s) < 0) >= 0
          }
        />
        <span>Autres</span>
      </label>
      <input
        type="text"
        name="others-input"
        onKeyUp={otherValueChanged}
        defaultValue={selected.find((s) => populationTypes.indexOf(s) < 0)}
      />
    </div>
  );
};
export default PopulationTypeField;
