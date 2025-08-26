import { CustomCellEditorProps } from "@ag-grid-community/react";
import React from "react";
import Select from "react-select";

const ChoicesEditor = (choices) => {
  return ({ value, onValueChange }: CustomCellEditorProps) => {
    const options = choices.map((v) => {
      return { value: v, label: v };
    });

    const handleChange = (ts) => {
      onValueChange(ts.map((v) => v.value));
    };

    return (
      <Select
        options={options}
        defaultValue={options.filter(
          (c) => (value || []).indexOf(c.value) >= 0,
        )}
        placeholder="Selectionner..."
        isMulti
        menuIsOpen={true}
        closeMenuOnSelect={false}
        onChange={handleChange}
      />
    );
  };
};
export default ChoicesEditor;
