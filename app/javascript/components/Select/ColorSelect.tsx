import React, { useState } from "react";

export interface ColorOption {
  readonly value: string;
  readonly label: string;
  readonly color: string;
  readonly isFixed?: boolean;
  readonly isDisabled?: boolean;
}

interface SelectProps {
  label?: string;
  options: ColorOption[];
  value: string | undefined;
  onChange: (e: string | undefined) => void;
}

const ColorSelect = ({ label, options, value, onChange }: SelectProps) => {
  const [currentValue, setCurrentValue] = useState(value);
  return (
    <div className="custom-select-wrapper">
      {label && (
        <label
          className="custom-select-label"
          style={{ display: "block", marginBottom: "0.5rem" }}
        >
          {label}
        </label>
      )}
      <div
        className="btn-group custom-color-switch"
        role="group"
        aria-label="Niveau de vigilance"
      >
        {options.map((option) => {
          return (
            <button
              key={option.value}
              type="button"
              className={`btn ${
                option.value === currentValue ? "selected" : "unselected"
              }`}
              style={{
                color: option.color,
                backgroundColor: option.color,
                borderColor: option.color,
              }}
              onClick={() => {
                setCurrentValue(option.value);
                onChange(option.value);
              }}
            >
              {option.label}
            </button>
          );
        })}
      </div>
    </div>
  );
};

export default ColorSelect;
