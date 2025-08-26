import React from "react";
import Select from "react-select";
import { useField } from "formik";

function SelectField(props) {
  const [field, state, { setValue, setTouched }] = useField(props.field.name);

  const onChange = (option) => {
    if (props.isMulti && props.flat) setValue(option.map((v) => v.value));
    else if (props.flat) setValue(option.value);
    else setValue(option);
  };

  return <Select {...props} onChange={onChange} onBlur={setTouched} />;
}

export default SelectField;
