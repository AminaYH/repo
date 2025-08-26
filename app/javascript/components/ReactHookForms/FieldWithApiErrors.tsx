import React from "react";

interface FieldWithApiErrorsProps {
  name: string;
  errors: any;
  registerCallBack: any;
  label: string;
  defaultValue?: string | number;
  placeholder?: string;
  type?: string;
  required?: boolean;
  min?: number;
  max?: number;
  step?: number;
  accept?: string;
}

const FieldWithApiErrors = ({
  name,
  errors,
  registerCallBack,
  label,
  defaultValue,
  placeholder = null,
  required = true,
  type = "text",
  ...otherInputAttributes
}: FieldWithApiErrorsProps) => {
  return (
    <div className="form-group row">
      <label className="col-sm-3 col-md-2 col-form-label" htmlFor={name}>
        {label}
      </label>
      <div className="col-sm-9 col-md-10">
        <input
          type={type}
          className={`${
            type === "checkbox" ? "sm-checkbox" : "form-control"
          }  ${errors[name] ? "is-invalid" : ""}`}
          placeholder={placeholder}
          defaultValue={defaultValue}
          id={name}
          required={required}
          {...registerCallBack(name, { required })}
          {...otherInputAttributes}
        />
        {errors[name] && (
          <div className="invalid-feedback">
            {errors[name].length > 1
              ? errors[name].map((error: any) => <div key={error}>{error}</div>)
              : errors[name]}
          </div>
        )}
      </div>
    </div>
  );
};

export default FieldWithApiErrors;
