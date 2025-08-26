import React from "react";

interface InputProps {
  label?: string;
  value: string | number;
  onChange: (e: React.ChangeEvent<HTMLInputElement>) => void;
  placeholder?: string;
  type?: string;
  unit?: string;
}

const Input = ({
  label,
  value,
  onChange,
  placeholder,
  type = "text",
  unit,
}: InputProps) => {
  return (
    <div className="custom-input-wrapper">
      {label && <label className="custom-input-label">{label}</label>}
      <div className="custom-input-container">
        <input
          type={type}
          className={`custom-input ${unit ? "custom-input-with-unit" : ""}`}
          value={value}
          onChange={onChange}
          placeholder={placeholder}
        />
        {unit && <span className="custom-input-unit">{unit}</span>}
      </div>
    </div>
  );
};

export default Input;
